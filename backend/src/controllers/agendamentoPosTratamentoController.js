const pool = require('../config/database');
const { horarioDentroDoFuncionamento } = require('../services/turmaService');

const falhar = (status, message) => {
  throw Object.assign(new Error(message), { status });
};

const validarId = valor => {
  const id = Number(valor);
  if (!Number.isSafeInteger(id) || id <= 0 || id > 2147483647) {
    falhar(400, 'Identificador inválido.');
  }
  return id;
};

const texto = (valor, obrigatorio = false) => {
  if (valor == null && !obrigatorio) return null;
  if (typeof valor !== 'string' || valor.length > 2000) {
    falhar(400, 'Texto inválido.');
  }
  const resultado = valor.trim();
  if (obrigatorio && !resultado) {
    falhar(400, 'Informe a justificativa.');
  }
  return resultado || null;
};

const agora = () => new Intl.DateTimeFormat('sv-SE', {
  timeZone: 'America/Sao_Paulo',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  second: '2-digit',
  hourCycle: 'h23'
}).format(new Date());

const validarHorario = body => {
  const data = body.data_agendamento;
  const horario = body.horario;

  if (typeof data !== 'string' ||
      !/^\d{4}-\d{2}-\d{2}$/.test(data) ||
      typeof horario !== 'string' ||
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(horario)) {
    falhar(400, 'Informe uma data e um horário válidos.');
  }

  const parsed = new Date(`${data}T00:00:00Z`);

  if (!Number.isFinite(parsed.getTime()) ||
      parsed.toISOString().slice(0, 10) !== data ||
      `${data} ${horario}:00` <= agora()) {
    falhar(400, 'O atendimento deve ser agendado para uma data futura.');
  }

  return {
    data,
    horario,
    observacoes: texto(body.observacoes)
  };
};

const executar = (operacao, transacao = false) => async (req, res) => {
  let connection;

  try {
    connection = await pool.getConnection();

    if (transacao) await connection.beginTransaction();

    const resultado = await operacao(connection, req);

    if (transacao) await connection.commit();

    return res.json({ success: true, ...resultado });
  } catch (error) {
    if (connection && transacao) {
      await connection.rollback().catch(() => {});
    }

    const status = [400, 403, 404, 409].includes(error.status)
      ? error.status
      : 500;

    if (status === 500) {
      console.error('Falha nos agendamentos:', error.code || error.name);
    }

    return res.status(status).json({
      error: status === 500
        ? 'Não foi possível processar o agendamento.'
        : error.message
    });
  } finally {
    if (connection) connection.release();
  }
};

const profissional = async (connection, req) => {
  const [rows] = await connection.execute(
    `SELECT id, nome_completo, upa_id
     FROM enfermeiros
     WHERE id = ? AND tipo_usuario = 'enfermeira'
     FOR UPDATE`,
    [req.userId]
  );

  if (!rows.length || !rows[0].upa_id) {
    falhar(403, 'Profissional não autorizado.');
  }

  return rows[0];
};

const acompanhamento = async (connection, req, id, bloquear = false) => {
  const enfermeira = req.userTable === 'enfermeiros';
  const campo = enfermeira ? 'upa_id' : 'usuario_id';
  const valor = enfermeira ? req.userUpaId : req.userId;

  const [rows] = await connection.execute(
    `SELECT * FROM acompanhamentos
     WHERE id = ? AND ${campo} = ?
     ${bloquear ? 'FOR UPDATE' : ''}`,
    [id, valor]
  );

  if (!rows.length) falhar(404, 'Acompanhamento não encontrado.');

  return rows[0];
};

const exigirAtivo = registro => {
  if (registro.status !== 'pos_tratamento' || registro.data_encerramento !== null) {
    falhar(409, 'O paciente não está em pós-tratamento ativo.');
  }
};

const obterAgendamento = async (connection, req, id) => {
  const [rows] = await connection.execute(
    'SELECT acompanhamento_id FROM agendamentos_pos_tratamento WHERE id = ?',
    [id]
  );

  if (!rows.length) falhar(404, 'Agendamento não encontrado.');

  const vinculo = await acompanhamento(
    connection, req, rows[0].acompanhamento_id, true
  );

  const [registros] = await connection.execute(
    `SELECT *,
       DATE_FORMAT(data_agendamento, '%Y-%m-%d') AS data_formatada,
       TIME_FORMAT(horario, '%H:%i:%s') AS horario_formatado
     FROM agendamentos_pos_tratamento
     WHERE id = ? FOR UPDATE`,
    [id]
  );

  if (!registros.length) falhar(404, 'Agendamento não encontrado.');

  const registro = registros[0];

  if (registro.status !== 'agendado') {
    falhar(409, 'Este agendamento já foi finalizado.');
  }

  return { registro, vinculo };
};

const exigirFuturo = registro => {
  if (`${registro.data_formatada} ${registro.horario_formatado}` <= agora()) {
    falhar(409, 'O horário deste atendimento já passou.');
  }
};

const verificarFuncionamento = async (connection, upaId, dados) => {
  const [unidades] = await connection.execute(
    'SELECT horario FROM upas WHERE id = ?',
    [upaId]
  );

  if (!unidades.length) {
    falhar(404, 'Unidade não encontrada.');
  }

  if (!horarioDentroDoFuncionamento(
    unidades[0].horario,
    dados.data,
    dados.horario
  )) {
    falhar(400, 'O atendimento está fora do horário de funcionamento da unidade.');
  }
};

const verificarConflito = async (
  connection, enfermeiroId, vinculoId, dados, ignorarId = 0
) => {
  const [rows] = await connection.execute(
    `SELECT id FROM agendamentos_pos_tratamento
     WHERE status = 'agendado'
       AND data_agendamento = ?
       AND horario = ?
       AND (enfermeiro_id = ? OR acompanhamento_id = ?)
       AND id <> ?
     FOR UPDATE`,
    [dados.data, dados.horario, enfermeiroId, vinculoId, ignorarId]
  );

  if (rows.length) {
    falhar(409, 'Já existe um atendimento agendado neste horário.');
  }
};

const notificar = async (connection, usuarioId, titulo, mensagem, tipo = 'info') => {
  await connection.execute(
    `INSERT INTO notificacoes (usuario_id, titulo, mensagem, tipo)
     VALUES (?, ?, ?, ?)`,
    [usuarioId, titulo, mensagem, tipo]
  );
};

const formatarData = data => data.split('-').reverse().join('/');

const inserir = async (connection, vinculo, enfermeira, dados, anterior = null) => {
  const [resultado] = await connection.execute(
    `INSERT INTO agendamentos_pos_tratamento
     (acompanhamento_id, enfermeiro_id, enfermeiro_nome,
      data_agendamento, horario, observacoes, agendamento_anterior_id)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [
      vinculo.id,
      enfermeira.id,
      enfermeira.nome_completo,
      dados.data,
      dados.horario,
      dados.observacoes,
      anterior
    ]
  );

  return resultado.insertId;
};

const pendente = async (connection, acompanhamentoId) => {
  const [rows] = await connection.execute(
    `SELECT * FROM solicitacoes_pos_tratamento
     WHERE acompanhamento_id = ? AND status = 'pendente'
     FOR UPDATE`,
    [acompanhamentoId]
  );

  return rows[0] || null;
};

const impedirEncerramentoPendente = async (connection, vinculo) => {
  const solicitacao = await pendente(connection, vinculo.id);

  if (solicitacao?.tipo === 'encerramento') {
    falhar(409, 'Existe uma solicitação de encerramento pendente.');
  }
};

const exigirReabertura = async (connection, vinculo) => {
  if (!['encerrado', 'interrompido'].includes(vinculo.status) || !vinculo.data_encerramento || !vinculo.data_inicio_pos_tratamento) falhar(409, 'Acompanhamento indisponível para reabertura.');
  const [ativos] = await connection.execute(`SELECT id FROM acompanhamentos WHERE usuario_id = ? AND id <> ? AND status IN ('em_tratamento','pos_tratamento') AND data_encerramento IS NULL FOR UPDATE`, [vinculo.usuario_id, vinculo.id]);
  if (ativos.length) falhar(409, 'Já existe outro acompanhamento ativo.');
  const [matriculas] = await connection.execute(
    `SELECT id FROM matriculas
     WHERE usuario_id = ?
       AND status IN ('matriculado', 'em_espera')
     FOR UPDATE`,
    [vinculo.usuario_id]
  );
  if (matriculas.length) {
    falhar(409, 'Já existe uma matrícula ativa ou em espera.');
  }
};

const criarSolicitacaoInterna = async (connection, vinculo, body) => {
  const tipo = body.tipo;
  if (tipo === 'reabertura') await exigirReabertura(connection, vinculo);
  else exigirAtivo(vinculo);
  const motivo = texto(body.motivo, true);

  if (!['novo_atendimento', 'encerramento', 'reabertura'].includes(tipo)) {
    falhar(400, 'Tipo de solicitação inválido.');
  }

  if (await pendente(connection, vinculo.id)) {
    falhar(409, 'Já existe uma solicitação pendente.');
  }

  let data = null;
  let horario = null;

  if (tipo === 'novo_atendimento') {
    const [agendados] = await connection.execute(
      `SELECT id FROM agendamentos_pos_tratamento
       WHERE acompanhamento_id = ? AND status = 'agendado'
       FOR UPDATE`,
      [vinculo.id]
    );

    if (agendados.length) {
      falhar(409, 'Já existe um atendimento agendado.');
    }

    data = body.data_preferencial || null;
    horario = body.horario_preferencial || null;

    if (data !== null) {
      const parsed = new Date(`${data}T00:00:00Z`);

      if (
        typeof data !== 'string' ||
        !/^\d{4}-\d{2}-\d{2}$/.test(data) ||
        !Number.isFinite(parsed.getTime()) ||
        parsed.toISOString().slice(0, 10) !== data ||
        data < agora().slice(0, 10)
      ) {
        falhar(400, 'Data preferencial inválida.');
      }
    }

    if (horario !== null) {
      if (
        typeof horario !== 'string' ||
        !/^([01]\d|2[0-3]):[0-5]\d$/.test(horario)
      ) {
        falhar(400, 'Horário preferencial inválido.');
      }
    }

    if (data && horario) {
      validarHorario({ data_agendamento: data, horario });
      await verificarFuncionamento(
        connection, vinculo.upa_id, { data, horario }
      );
    }
  }

  const [resultado] = await connection.execute(
    `INSERT INTO solicitacoes_pos_tratamento
     (acompanhamento_id, tipo, motivo, data_preferencial,
      horario_preferencial)
     VALUES (?, ?, ?, ?, ?)`,
    [vinculo.id, tipo, motivo, data, horario]
  );

  await notificar(
    connection,
    vinculo.usuario_id,
    'Solicitação enviada',
    tipo === 'reabertura' ? 'Sua solicitação de reabertura aguarda avaliação da equipe.' : tipo === 'encerramento'
      ? 'Sua solicitação de encerramento aguarda avaliação da equipe.'
      : 'Sua solicitação de atendimento aguarda avaliação da equipe.'
  );

  return resultado.insertId;
};

const criarSolicitacao = executar(async (connection, req) => {
  const vinculo = await acompanhamento(
    connection, req, validarId(req.params.acompanhamentoId), true
  );

  const id = await criarSolicitacaoInterna(
    connection, vinculo, req.body || {}
  );

  return { id, message: 'Solicitação enviada com sucesso.' };
}, true);

const consultaSolicitacoes = `
  SELECT s.id, s.acompanhamento_id, s.tipo, s.status, s.motivo,
    DATE_FORMAT(s.data_preferencial, '%Y-%m-%d') AS data_preferencial,
    TIME_FORMAT(s.horario_preferencial, '%H:%i') AS horario_preferencial,
    s.agendamento_id, s.enfermeiro_id, s.enfermeiro_nome,
    s.justificativa_resolucao,
    DATE_FORMAT(s.data_resolucao, '%Y-%m-%d %H:%i:%s') AS data_resolucao,
    DATE_FORMAT(s.created_at, '%Y-%m-%d %H:%i:%s') AS created_at,
    a.usuario_id, u.nome_completo AS paciente_nome
  FROM solicitacoes_pos_tratamento s
  JOIN acompanhamentos a ON a.id = s.acompanhamento_id
  JOIN usuarios u ON u.id = a.usuario_id
`;

const listarSolicitacoesPaciente = executar(async (connection, req) => {
  const vinculo = await acompanhamento(
    connection, req, validarId(req.params.acompanhamentoId)
  );

  const [solicitacoes] = await connection.execute(
    `${consultaSolicitacoes}
     WHERE s.acompanhamento_id = ?
     ORDER BY s.id DESC`,
    [vinculo.id]
  );

  const [interrupcoes] = await connection.execute(`SELECT i.*, DATE_FORMAT(i.data_encerramento,'%Y-%m-%d') AS data_encerramento FROM interrupcoes_pos_tratamento i WHERE i.acompanhamento_id = ? ORDER BY i.id DESC`, [vinculo.id]);
  const [profissionais] = await connection.execute('SELECT nome_completo FROM enfermeiros WHERE id = ?', [vinculo.enfermeiro_encerramento_id || 0]);
  return { solicitacoes, interrupcoes, interrupcao: vinculo.status === 'interrompido' ? { motivo: vinculo.motivo_encerramento, profissional: profissionais[0]?.nome_completo || null, data: vinculo.data_encerramento } : null };
});

const listarSolicitacoesEnfermeira = executar(async (connection, req) => {
  const enfermeira = await profissional(connection, req);

  const parametros = [enfermeira.upa_id];
  let filtro = '';

  if (req.query.acompanhamentoId) {
    filtro = ' AND s.acompanhamento_id = ?';
    parametros.push(validarId(req.query.acompanhamentoId));
  }

  const [solicitacoes] = await connection.execute(
    `${consultaSolicitacoes}
     WHERE a.upa_id = ? ${filtro}
     ORDER BY CASE WHEN s.status = 'pendente' THEN 0 ELSE 1 END,
       s.id DESC`,
    parametros
  );

  return {
    solicitacoes,
    pendentes: solicitacoes.filter(s => s.status === 'pendente').length
  };
});

const obterSolicitacao = async (connection, req) => {
  const id = validarId(req.params.id);

  const [rows] = await connection.execute(
    `SELECT acompanhamento_id
     FROM solicitacoes_pos_tratamento WHERE id = ?`,
    [id]
  );

  if (!rows.length) falhar(404, 'Solicitação não encontrada.');

  const vinculo = await acompanhamento(
    connection, req, rows[0].acompanhamento_id, true
  );

  const [registros] = await connection.execute(
    `SELECT * FROM solicitacoes_pos_tratamento
     WHERE id = ? FOR UPDATE`,
    [id]
  );

  const solicitacao = registros[0];

  if (!solicitacao || solicitacao.status !== 'pendente') {
    falhar(409, 'Esta solicitação já foi finalizada.');
  }

  if (solicitacao.tipo !== 'reabertura') exigirAtivo(vinculo);
  return { solicitacao, vinculo };
};

const cancelarSolicitacao = executar(async (connection, req) => {
  const { solicitacao } = await obterSolicitacao(connection, req);

  await connection.execute(
    `UPDATE solicitacoes_pos_tratamento
     SET status = 'cancelada',
         justificativa_resolucao = 'Cancelada pelo paciente.',
         data_resolucao = NOW(), updated_at = NOW()
     WHERE id = ?`,
    [solicitacao.id]
  );

  return { message: 'Solicitação cancelada com sucesso.' };
}, true);

const resolverSolicitacao = executar(async (connection, req) => {
  const enfermeira = await profissional(connection, req);
  const { solicitacao, vinculo } = await obterSolicitacao(connection, req);
  const body = req.body || {};

  if (enfermeira.upa_id !== vinculo.upa_id) {
    falhar(403, 'Unidade não autorizada.');
  }

  const decisao = body.decisao;

  if (!['atendida', 'recusada'].includes(decisao)) {
    falhar(400, 'Decisão inválida.');
  }

  const justificativa = texto(
    body.justificativa,
    decisao === 'recusada' || solicitacao.tipo === 'encerramento'
  );

  let agendamentoId = null;

  if (decisao === 'atendida') {
    if (solicitacao.tipo === 'novo_atendimento') {
      const dados = validarHorario(body);

      const [agendados] = await connection.execute(
        `SELECT id FROM agendamentos_pos_tratamento
         WHERE acompanhamento_id = ? AND status = 'agendado'
         FOR UPDATE`,
        [vinculo.id]
      );

      if (agendados.length) {
        falhar(409, 'Já existe um atendimento agendado.');
      }

      await impedirEncerramentoPendente(connection, vinculo);

  await verificarFuncionamento(connection, vinculo.upa_id, dados);
      await verificarConflito(
        connection, enfermeira.id, vinculo.id, dados
      );

      agendamentoId = await inserir(
        connection, vinculo, enfermeira, dados
      );

      await notificar(
        connection,
        vinculo.usuario_id,
        'Atendimento solicitado agendado',
        `Seu atendimento foi agendado para ${formatarData(dados.data)}, às ${dados.horario}.`
      );
    }
  }

  await connection.execute(
    `UPDATE solicitacoes_pos_tratamento
     SET status = ?, agendamento_id = ?, enfermeiro_id = ?,
         enfermeiro_nome = ?, justificativa_resolucao = ?,
         data_resolucao = NOW(), updated_at = NOW()
     WHERE id = ?`,
    [
      decisao, agendamentoId, enfermeira.id,
      enfermeira.nome_completo, justificativa, solicitacao.id
    ]
  );

  if (decisao === 'atendida' && solicitacao.tipo === 'encerramento') {
    const acompanhamentoService = require('../services/acompanhamentoService');

    const status = body.status_encerramento || 'interrompido';

    if (!['encerrado', 'interrompido'].includes(status)) {
      falhar(400, 'Situação de encerramento inválida.');
    }

    await acompanhamentoService.finalizar(
      connection, vinculo.id, vinculo.upa_id,
      enfermeira.id, status, justificativa, 'paciente', solicitacao.id
    );

    await notificar(
      connection,
      vinculo.usuario_id,
      'Solicitação de encerramento atendida',
      'Seu acompanhamento foi finalizado. Seus registros permanecem disponíveis.'
    );
  }

  if (decisao === 'atendida' && solicitacao.tipo === 'reabertura') {
    await exigirReabertura(connection, vinculo);
    await connection.execute(`INSERT INTO interrupcoes_pos_tratamento (acompanhamento_id, data_encerramento, motivo, enfermeiro_id, solicitacao_reabertura_id, origem_interrupcao, solicitacao_encerramento_id) VALUES (?, ?, ?, ?, ?, ?, ?)`, [vinculo.id, vinculo.data_encerramento, vinculo.motivo_encerramento, vinculo.enfermeiro_encerramento_id, solicitacao.id, vinculo.origem_interrupcao, vinculo.solicitacao_encerramento_id]);
    await connection.execute(`UPDATE acompanhamentos SET status = 'pos_tratamento', data_encerramento = NULL, motivo_encerramento = NULL, enfermeiro_encerramento_id = NULL, origem_interrupcao = NULL, solicitacao_encerramento_id = NULL, updated_at = NOW() WHERE id = ?`, [vinculo.id]);
    await notificar(connection, vinculo.usuario_id, 'Acompanhamento reaberto', 'Sua solicitação foi aprovada. Seu pós-tratamento está ativo novamente.');
  }

  if (decisao === 'recusada') {
    await notificar(
      connection,
      vinculo.usuario_id,
      'Solicitação não atendida',
      `Justificativa da equipe: ${justificativa}`,
      'alerta'
    );
  }

  return {
    id: solicitacao.id,
    agendamento_id: agendamentoId,
    message: 'Solicitação resolvida com sucesso.'
  };
}, true);

const listar = executar(async (connection, req) => {
  const id = validarId(req.params.acompanhamentoId);
  const vinculo = await acompanhamento(connection, req, id);

  const [agendamentos] = await connection.execute(
    `SELECT g.id, g.acompanhamento_id, g.enfermeiro_id,
       g.enfermeiro_nome,
       DATE_FORMAT(g.data_agendamento, '%Y-%m-%d') AS data_agendamento,
       TIME_FORMAT(g.horario, '%H:%i') AS horario,
       g.observacoes, g.status, g.motivo_cancelamento,
       g.cancelado_por_tipo, g.cancelado_por_nome,
       g.data_cancelamento, g.agendamento_anterior_id,
       g.prontuario_registro_id, g.created_at, g.updated_at,
       u.nome AS upa_nome
     FROM agendamentos_pos_tratamento g
     JOIN acompanhamentos a ON a.id = g.acompanhamento_id
     JOIN upas u ON u.id = a.upa_id
     WHERE g.acompanhamento_id = ?
     ORDER BY g.data_agendamento DESC, g.horario DESC, g.id DESC`,
    [id]
  );

  const [unidades] = await connection.execute(
    'SELECT horario FROM upas WHERE id = ?',
    [vinculo.upa_id]
  );

  if (!unidades.length) {
    falhar(404, 'Unidade não encontrada.');
  }

  const funcionamento = unidades[0].horario;
  const periodos = {};

  const formatarHora = minuto =>
    `${String(Math.floor(minuto / 60)).padStart(2, '0')}:${String(minuto % 60).padStart(2, '0')}`;

  for (let dia = 1; dia <= 7; dia++) {
    const data = `2026-01-${String(dia + 4).padStart(2, '0')}`;
    const intervalos = [];
    let inicio = null;

    for (let minuto = 0; minuto <= 1440; minuto++) {
      const aberto = minuto < 1440 &&
        horarioDentroDoFuncionamento(
          funcionamento,
          data,
          formatarHora(minuto)
        );

      if (aberto && inicio === null) {
        inicio = minuto;
      }

      if (!aberto && inicio !== null) {
        intervalos.push({
          inicio: formatarHora(inicio),
          fim: formatarHora(minuto)
        });

        inicio = null;
      }
    }

    periodos[dia] = intervalos;
  }

  return { agendamentos, funcionamento, periodos };
});

const criar = executar(async (connection, req) => {
  const dados = validarHorario(req.body);
  const enfermeira = await profissional(connection, req);

  const vinculo = await acompanhamento(
    connection, req, validarId(req.params.acompanhamentoId), true
  );

  exigirAtivo(vinculo);

  if (enfermeira.upa_id !== vinculo.upa_id) {
    falhar(403, 'Unidade não autorizada.');
  }

  await impedirEncerramentoPendente(connection, vinculo);

  await verificarFuncionamento(connection, vinculo.upa_id, dados);

  await verificarConflito(connection, enfermeira.id, vinculo.id, dados);

  const id = await inserir(connection, vinculo, enfermeira, dados);

  await connection.execute(
    `UPDATE solicitacoes_pos_tratamento
     SET status = 'atendida', agendamento_id = ?,
         enfermeiro_id = ?, enfermeiro_nome = ?,
         data_resolucao = NOW(), updated_at = NOW()
     WHERE acompanhamento_id = ?
       AND tipo = 'novo_atendimento' AND status = 'pendente'`,
    [id, enfermeira.id, enfermeira.nome_completo, vinculo.id]
  );

  await notificar(
    connection,
    vinculo.usuario_id,
    'Novo retorno agendado',
    `Seu atendimento presencial foi agendado para ${formatarData(dados.data)}, às ${dados.horario}.`
  );

  return { id, message: 'Retorno agendado com sucesso.' };
}, true);

const reagendar = executar(async (connection, req) => {
  const dados = validarHorario(req.body);
  const enfermeira = await profissional(connection, req);
  const { registro, vinculo } = await obterAgendamento(
    connection, req, validarId(req.params.id)
  );

  exigirAtivo(vinculo);

  if (enfermeira.upa_id !== vinculo.upa_id) {
    falhar(403, 'Unidade não autorizada.');
  }

  await impedirEncerramentoPendente(connection, vinculo);

  await verificarFuncionamento(connection, vinculo.upa_id, dados);

  await verificarConflito(
    connection, enfermeira.id, vinculo.id, dados, registro.id
  );

  await connection.execute(
    `UPDATE agendamentos_pos_tratamento
     SET status = 'reagendado', updated_at = NOW()
     WHERE id = ?`,
    [registro.id]
  );

  const id = await inserir(
    connection, vinculo, enfermeira, dados, registro.id
  );

  await notificar(
    connection,
    vinculo.usuario_id,
    'Retorno reagendado',
    `Seu atendimento foi transferido para ${formatarData(dados.data)}, às ${dados.horario}.`
  );

  return { id, message: 'Retorno reagendado com sucesso.' };
}, true);

const cancelar = executar(async (connection, req) => {
  const motivo = texto(req.body.motivo, true);
  const enfermeira = req.userTable === 'enfermeiros';
  const ator = enfermeira ? await profissional(connection, req) : null;

  const { registro, vinculo } = await obterAgendamento(
    connection, req, validarId(req.params.id)
  );

  exigirAtivo(vinculo);

  if (enfermeira && ator.upa_id !== vinculo.upa_id) {
    falhar(403, 'Unidade não autorizada.');
  }

  if (!enfermeira) exigirFuturo(registro);

  let nome;

  if (enfermeira) {
    nome = ator.nome_completo;
  } else {
    const [rows] = await connection.execute(
      'SELECT nome_completo FROM usuarios WHERE id = ?',
      [req.userId]
    );

    if (!rows.length) falhar(404, 'Paciente não encontrado.');

    nome = rows[0].nome_completo;
  }

  await connection.execute(
    `UPDATE agendamentos_pos_tratamento
     SET status = 'cancelado',
         motivo_cancelamento = ?,
         cancelado_por_tipo = ?,
         cancelado_por_id = ?,
         cancelado_por_nome = ?,
         data_cancelamento = NOW(),
         updated_at = NOW()
     WHERE id = ?`,
    [
      motivo,
      enfermeira ? 'enfermeira' : 'paciente',
      req.userId,
      nome,
      registro.id
    ]
  );

  await notificar(
    connection,
    vinculo.usuario_id,
    'Retorno cancelado',
    enfermeira
      ? 'Seu atendimento foi cancelado pela profissional responsável.'
      : 'Seu cancelamento foi registrado. A unidade poderá agendar um novo retorno.',
    'alerta'
  );

  let solicitacaoId = null;

  if (req.body.solicitacao != null) {
    if (enfermeira) {
      falhar(403, 'Solicitação restrita ao paciente.');
    }

    solicitacaoId = await criarSolicitacaoInterna(
      connection,
      vinculo,
      req.body.solicitacao
    );
  }

  return {
    id: registro.id,
    solicitacao_id: solicitacaoId,
    message: solicitacaoId
      ? 'Atendimento cancelado e solicitação enviada.'
      : 'Retorno cancelado com sucesso.'
  };
}, true);

const registrarFalta = executar(async (connection, req) => {
  const enfermeira = await profissional(connection, req);

  const { registro, vinculo } = await obterAgendamento(
    connection, req, validarId(req.params.id)
  );

  exigirAtivo(vinculo);

  if (enfermeira.upa_id !== vinculo.upa_id) {
    falhar(403, 'Unidade não autorizada.');
  }

  if (`${registro.data_formatada} ${registro.horario_formatado}` >= agora()) {
    falhar(409, 'O horário do atendimento ainda não passou.');
  }

  await connection.execute(
    `UPDATE agendamentos_pos_tratamento
     SET status = 'nao_compareceu', updated_at = NOW()
     WHERE id = ?`,
    [registro.id]
  );

  await notificar(
    connection,
    vinculo.usuario_id,
    'Não comparecimento registrado',
    'Entre em contato com a unidade para combinar um novo atendimento.',
    'alerta'
  );

  return { id: registro.id, message: 'Não comparecimento registrado.' };
}, true);

module.exports = {
  criarSolicitacao,
  listarSolicitacoesPaciente,
  listarSolicitacoesEnfermeira,
  cancelarSolicitacao,
  resolverSolicitacao,
  listar,
  criar,
  reagendar,
  cancelar,
  registrarFalta
};
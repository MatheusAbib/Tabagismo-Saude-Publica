const pool = require('../config/database');

const tiposAtendimento = [
  'avaliacao_inicial',
  'acompanhamento',
  'atendimento_individual',
  'encerramento',
  'pos_tratamento'
];

const situacoesTabagismo = [
  'fumando',
  'reduzindo',
  'sem_fumar',
  'recaida',
  'nao_informado'
];

function falhar(status, message) {
  const error = new Error(message);
  error.status = status;
  throw error;
}

function validarId(valor, campo) {
  const numero = Number(valor);

  if (!/^\d+$/.test(String(valor)) ||
      !Number.isSafeInteger(numero) ||
      numero <= 0 ||
      numero > 2147483647) {
    falhar(400, `${campo} inválido.`);
  }

  return numero;
}

function texto(valor, campo, obrigatorio = false) {
  if (valor != null && typeof valor !== 'string') {
    falhar(400, `${campo} inválido.`);
  }

  const resultado = (valor || '').trim();

  if (obrigatorio && !resultado) {
    falhar(400, `Informe ${campo.toLowerCase()}.`);
  }

  if (resultado.length > 10000) {
    falhar(400, `${campo} excede o limite permitido.`);
  }

  return resultado || null;
}

function validarData(valor) {
  if (typeof valor !== 'string' ||
      !/^\d{4}-\d{2}-\d{2}$/.test(valor)) {
    falhar(400, 'Informe uma data de atendimento válida.');
  }

  const data = new Date(`${valor}T00:00:00Z`);

  if (Number.isNaN(data.getTime()) ||
      data.toISOString().slice(0, 10) !== valor ||
      valor < '1900-01-01') {
    falhar(400, 'Data de atendimento inválida.');
  }

  const partes = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'America/Sao_Paulo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit'
  }).formatToParts(new Date());

  const obter = tipo => partes.find(p => p.type === tipo).value;
  const hoje = `${obter('year')}-${obter('month')}-${obter('day')}`;

  if (valor > hoje) {
    falhar(400, 'A data do atendimento não pode ser futura.');
  }

  return valor;
}

function validarDados(body) {
  const tipo = body.tipoAtendimento || 'acompanhamento';
  const situacao = body.situacaoTabagismo || 'nao_informado';

  if (!tiposAtendimento.includes(tipo)) {
    falhar(400, 'Tipo de atendimento inválido.');
  }

  if (!situacoesTabagismo.includes(situacao)) {
    falhar(400, 'Situação do tabagismo inválida.');
  }

  let cigarros = null;

  if (body.cigarrosPorDia != null && body.cigarrosPorDia !== '') {
    cigarros = Number(body.cigarrosPorDia);

    if (!/^\d+$/.test(String(body.cigarrosPorDia)) ||
        !Number.isSafeInteger(cigarros) ||
        cigarros < 0 ||
        cigarros > 2147483647) {
      falhar(400, 'Consumo diário de cigarros inválido.');
    }
  }

  if (situacao === 'sem_fumar' && cigarros > 0) {
    falhar(400, 'O consumo deve ser zero quando o paciente está sem fumar.');
  }

  return {
    data: validarData(body.dataAtendimento),
    tipo,
    situacao,
    cigarros,
    sintomas: texto(body.sintomas, 'Sintomas'),
    observacoes: texto(body.observacoes, 'Observações', true),
    orientacoes: texto(body.orientacoes, 'Orientações'),
    encaminhamentos: texto(body.encaminhamentos, 'Encaminhamentos')
  };
}

async function obterProfissional(req, db = pool, bloquear = false) {
  if (req.userTipo !== 'enfermeira' ||
      req.userTable !== 'enfermeiros') {
    falhar(403, 'Acesso restrito aos profissionais de saúde.');
  }

  const [rows] = await db.execute(
    `SELECT e.id, e.nome_completo, e.upa_id, u.nome AS upa_nome
     FROM enfermeiros e
     INNER JOIN upas u ON u.id = e.upa_id
     WHERE e.id = ? AND e.tipo_usuario = 'enfermeira'
     ${bloquear ? 'FOR UPDATE' : ''}`,
    [req.userId]
  );

  if (!rows.length) {
    falhar(403, 'Profissional sem unidade de atendimento vinculada.');
  }

  return rows[0];
}

async function verificarPaciente(usuarioId, upaId, db = pool) {
  const [rows] = await db.execute(
    `SELECT u.id
     FROM usuarios u
     WHERE u.id = ?
       AND (
         EXISTS (
           SELECT 1 FROM matriculas m
           WHERE m.usuario_id = u.id
             AND m.upa_id = ?
             AND m.status = 'matriculado'
         )
         OR EXISTS (
           SELECT 1
           FROM alunos_concluidos ac
           INNER JOIN turmas_concluidas tc
             ON tc.id = ac.turma_concluida_id
           WHERE ac.usuario_id = u.id
             AND tc.upa_id = ?
         )
       )`,
    [usuarioId, upaId, upaId]
  );

  if (!rows.length) {
    falhar(404, 'Paciente não encontrado nesta unidade.');
  }
}

async function obterRegistro(id, upaId, db = pool, bloquear = false) {
  const [rows] = await db.execute(
    `SELECT p.*,
            DATE_FORMAT(p.data_atendimento, '%Y-%m-%d') AS data_atendimento
     FROM prontuario_registros p
     WHERE p.id = ? AND p.upa_id = ?
     ${bloquear ? 'FOR UPDATE' : ''}`,
    [id, upaId]
  );

  if (!rows.length) {
    falhar(404, 'Registro não encontrado.');
  }

  return rows[0];
}

async function inserirRegistro(db, contexto, dados, anterior = null, motivo = null) {
  const [result] = await db.execute(
    `INSERT INTO prontuario_registros (
       usuario_id,
       enfermeiro_id,
       enfermeiro_nome,
       upa_id,
       upa_nome,
       matricula_id,
       turma_id,
       turma_horario,
       cronograma_id,
       numero_aula,
       data_atendimento,
       tipo_atendimento,
       situacao_tabagismo,
       cigarros_por_dia,
       sintomas,
       observacoes,
       orientacoes,
       encaminhamentos,
       registro_anterior_id,
       motivo_correcao
     ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      contexto.usuarioId,
      contexto.enfermeiroId,
      contexto.enfermeiroNome,
      contexto.upaId,
      contexto.upaNome,
      contexto.matriculaId,
      contexto.turmaId,
      contexto.turmaHorario,
      contexto.cronogramaId,
      contexto.numeroAula,
      dados.data,
      dados.tipo,
      dados.situacao,
      dados.cigarros,
      dados.sintomas,
      dados.observacoes,
      dados.orientacoes,
      dados.encaminhamentos,
      anterior,
      motivo
    ]
  );

  return result.insertId;
}

function responderErro(res, error) {
  if (error.status) {
    return res.status(error.status).json({
      success: false,
      error: error.message
    });
  }

  console.error('Erro no prontuário:', error.code || error.name);

  return res.status(500).json({
    success: false,
    error: 'Não foi possível concluir a operação no prontuário.'
  });
}

async function transacao(operacao) {
  const connection = await pool.getConnection();

  try {
    await connection.beginTransaction();
    const resultado = await operacao(connection);
    await connection.commit();
    return resultado;
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }
}

exports.listar = async (req, res) => {
  try {
    const profissional = await obterProfissional(req);
    const usuarioId = validarId(req.params.usuarioId, 'Paciente');

    await verificarPaciente(usuarioId, profissional.upa_id);

    const [registros] = await pool.execute(
      `SELECT p.*,
              DATE_FORMAT(p.data_atendimento, '%Y-%m-%d') AS data_atendimento,
              EXISTS (
                SELECT 1 FROM prontuario_registros c
                WHERE c.registro_anterior_id = p.id
              ) AS possui_correcao
       FROM prontuario_registros p
       WHERE p.usuario_id = ? AND p.upa_id = ?
       ORDER BY p.data_atendimento DESC, p.id DESC`,
      [usuarioId, profissional.upa_id]
    );

    const [matriculas] = await pool.execute(
      `SELECT m.id, m.turma_horario, m.status
       FROM matriculas m
       WHERE m.usuario_id = ?
         AND m.upa_id = ?
         AND m.status = 'matriculado'
       ORDER BY m.id DESC`,
      [usuarioId, profissional.upa_id]
    );

    res.set('Cache-Control', 'no-store');

    return res.json({
      success: true,
      registros,
      matriculas,
      total: registros.length
    });
  } catch (error) {
    return responderErro(res, error);
  }
};

exports.detalhar = async (req, res) => {
  try {
    const profissional = await obterProfissional(req);
    const id = validarId(req.params.id, 'Registro');
    const registro = await obterRegistro(id, profissional.upa_id);

    await verificarPaciente(registro.usuario_id, profissional.upa_id);

    res.set('Cache-Control', 'no-store');

    return res.json({
      success: true,
      registro
    });
  } catch (error) {
    return responderErro(res, error);
  }
};


async function notificarPaciente(db, usuarioId, correcao = false) {
  const titulo = correcao
    ? 'Atendimento atualizado'
    : 'Novo atendimento registrado';

  const mensagem = correcao
    ? 'Um registro do seu acompanhamento foi atualizado.'
    : 'Um novo registro está disponível em Meu acompanhamento.';

  await db.execute(
    `INSERT INTO notificacoes (
       usuario_id,
       titulo,
       mensagem,
       tipo,
       acao_url
     ) VALUES (?, ?, ?, ?, ?)`,
    [usuarioId, titulo, mensagem, 'info', null]
  );
}

exports.criar = async (req, res) => {
  try {
    const body = req.body || {};
    const usuarioId = validarId(body.usuarioId, 'Paciente');
    const dados = validarDados(body);

    const id = await transacao(async db => {
      const profissional = await obterProfissional(req, db, true);

      await verificarPaciente(usuarioId, profissional.upa_id, db);

      const contexto = {
        usuarioId,
        enfermeiroId: profissional.id,
        enfermeiroNome: profissional.nome_completo,
        upaId: profissional.upa_id,
        upaNome: profissional.upa_nome,
        matriculaId: null,
        turmaId: null,
        turmaHorario: null,
        cronogramaId: null,
        numeroAula: null
      };

      if (body.matriculaId != null) {
        const matriculaId = validarId(body.matriculaId, 'Matrícula');

        const [matriculas] = await db.execute(
          `SELECT id, turma_horario
           FROM matriculas
           WHERE id = ?
             AND usuario_id = ?
             AND upa_id = ?
             AND status = 'matriculado'
           FOR UPDATE`,
          [matriculaId, usuarioId, profissional.upa_id]
        );

        if (!matriculas.length) {
          falhar(400, 'Matrícula inválida para este paciente.');
        }

        contexto.matriculaId = matriculas[0].id;
        contexto.turmaHorario = matriculas[0].turma_horario;

        const [turmas] = await db.execute(
          `SELECT id
           FROM turmas
           WHERE upa_id = ?
             AND CONCAT(dia_semana, ' - ', horario) = ?
           FOR UPDATE`,
          [profissional.upa_id, contexto.turmaHorario]
        );

        if (turmas.length !== 1) {
          falhar(409, 'Não foi possível identificar a turma da matrícula.');
        }

        contexto.turmaId = turmas[0].id;
      }

      if (!contexto.matriculaId && dados.tipo !== 'pos_tratamento') {
        falhar(400, 'Selecione uma matrícula ativa.');
      }

      if (dados.tipo === 'pos_tratamento') {
        const [historico] = await db.execute(
          `SELECT ac.id
           FROM alunos_concluidos ac
           INNER JOIN turmas_concluidas tc
             ON tc.id = ac.turma_concluida_id
           WHERE ac.usuario_id = ?
             AND tc.upa_id = ?
             AND tc.tipo_encerramento = 'concluida'
           LIMIT 1`,
          [usuarioId, profissional.upa_id]
        );

        if (!historico.length) {
          falhar(400, 'O paciente não possui tratamento concluído nesta unidade.');
        }
      }

      if (body.cronogramaId != null) {
        if (!contexto.turmaId) {
          falhar(400, 'Selecione uma matrícula antes de vincular uma aula.');
        }

        const cronogramaId = validarId(body.cronogramaId, 'Aula');

        const [aulas] = await db.execute(
          `SELECT id, numero_aula,
                  DATE_FORMAT(data, '%Y-%m-%d') AS data
           FROM cronograma
           WHERE id = ? AND turma_id = ?
           FOR UPDATE`,
          [cronogramaId, contexto.turmaId]
        );

        if (!aulas.length || aulas[0].data !== dados.data) {
          falhar(400, 'A aula não corresponde à turma ou à data do atendimento.');
        }

        contexto.cronogramaId = aulas[0].id;
        contexto.numeroAula = aulas[0].numero_aula;
      }

      const registroId = await inserirRegistro(db, contexto, dados);

      await notificarPaciente(db, contexto.usuarioId);

      return registroId;
    });

    return res.status(201).json({
      success: true,
      message: 'Atendimento registrado com sucesso.',
      id
    });
  } catch (error) {
    return responderErro(res, error);
  }
};

exports.corrigir = async (req, res) => {
  try {
    const body = req.body || {};
    const registroId = validarId(req.params.id, 'Registro');
    const motivo = texto(body.motivoCorrecao, 'Motivo da correção', true);

    const id = await transacao(async db => {
      const profissional = await obterProfissional(req, db, true);

      const original = await obterRegistro(
        registroId,
        profissional.upa_id,
        db,
        true
      );

      await verificarPaciente(
        original.usuario_id,
        profissional.upa_id,
        db
      );

      const [correcoes] = await db.execute(
        `SELECT id
         FROM prontuario_registros
         WHERE registro_anterior_id = ?
         FOR UPDATE`,
        [registroId]
      );

      if (correcoes.length) {
        falhar(409, 'Este registro já foi corrigido. Utilize a versão mais recente.');
      }

      const dados = validarDados({
        dataAtendimento: original.data_atendimento,
        tipoAtendimento: original.tipo_atendimento,
        situacaoTabagismo: body.situacaoTabagismo,
        cigarrosPorDia: body.cigarrosPorDia,
        sintomas: body.sintomas,
        observacoes: body.observacoes,
        orientacoes: body.orientacoes,
        encaminhamentos: body.encaminhamentos
      });

      const contexto = {
        usuarioId: original.usuario_id,
        enfermeiroId: profissional.id,
        enfermeiroNome: profissional.nome_completo,
        upaId: original.upa_id,
        upaNome: original.upa_nome,
        matriculaId: original.matricula_id,
        turmaId: original.turma_id,
        turmaHorario: original.turma_horario,
        cronogramaId: original.cronograma_id,
        numeroAula: original.numero_aula
      };

      const novoRegistroId = await inserirRegistro(
        db,
        contexto,
        dados,
        registroId,
        motivo
      );

      await notificarPaciente(db, contexto.usuarioId, true);

      return novoRegistroId;
    });

    return res.status(201).json({
      success: true,
      message: 'Correção registrada com sucesso. O registro original foi preservado.',
      id
    });
  } catch (error) {
    return responderErro(res, error);
  }
};

exports.listarMeuProntuario = async (req, res) => {
  try {
    res.set('Cache-Control', 'no-store, private');

    if (req.userTipo !== 'comum' || req.userTable !== 'usuarios') {
      falhar(403, 'Acesso restrito ao paciente.');
    }

    const usuarioId = validarId(req.userId, 'Usuário');

    const [usuarios] = await pool.execute(
      `SELECT id
       FROM usuarios
       WHERE id = ?
         AND COALESCE(is_admin, 0) = 0`,
      [usuarioId]
    );

    if (!usuarios.length) {
      falhar(403, 'Acesso não autorizado.');
    }

    const [registros] = await pool.execute(
      `SELECT
         p.id,
         p.enfermeiro_nome,
         p.upa_nome,
         p.turma_horario,
         p.numero_aula,
         DATE_FORMAT(p.data_atendimento, '%Y-%m-%d') AS data_atendimento,
         p.tipo_atendimento,
         p.situacao_tabagismo,
         p.cigarros_por_dia,
         p.sintomas,
         p.observacoes,
         p.orientacoes,
         p.encaminhamentos,
         p.registro_anterior_id,
         p.motivo_correcao,
         EXISTS (
           SELECT 1
           FROM prontuario_registros c
           WHERE c.registro_anterior_id = p.id
             AND c.usuario_id = p.usuario_id
         ) AS possui_correcao
       FROM prontuario_registros p
       WHERE p.usuario_id = ?
       ORDER BY p.data_atendimento DESC, p.id DESC`,
      [usuarioId]
    );

    const vigentes = registros.filter(
      registro => Number(registro.possui_correcao) === 0
    );

    return res.json({
      success: true,
      registros,
      total: vigentes.length,
      totalRegistros: registros.length,
      ultimoAtendimento: vigentes.length
        ? vigentes[0].data_atendimento
        : null
    });
  } catch (error) {
    return responderErro(res, error);
  }
};

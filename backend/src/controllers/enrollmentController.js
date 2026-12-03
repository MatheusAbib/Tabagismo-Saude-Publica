const pool = require('../config/database');
const notificacaoController = require('./notificacaoController');

exports.createEnrollment = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({ message: 'Acesso não autorizado.' });
  }

  const userId = req.userId;
  const {
    upaId,
    turmaHorario,
    segundaOpcaoTurma,
    escolaridade,
    scoreFagestrom,
    medicamento,
    comorbidades
  } = req.body;

  if (!Number.isSafeInteger(Number(upaId)) ||
      Number(upaId) <= 0 ||
      !turmaHorario ||
      !escolaridade ||
      scoreFagestrom === undefined ||
      scoreFagestrom === null ||
      scoreFagestrom === '' ||
      medicamento === undefined ||
      medicamento === null ||
      medicamento === '') {
    return res.status(400).json({
      message: 'Campos obrigatórios não preenchidos.'
    });
  }

  let connection;
  let resultado;
  let upaNome;
  const categorias = [
    'cancer',
    'cardiovascular',
    'metabolico',
    'psiquiatrico',
    'respiratorio'
  ];

  if (
    !Number.isInteger(scoreFagestrom) ||
    scoreFagestrom < 0 ||
    scoreFagestrom > 10 ||
    typeof medicamento !== 'string' ||
    !medicamento.trim() ||
    !['Fundamental', 'Médio', 'Superior', 'Pós-graduação'].includes(escolaridade) ||
    !comorbidades ||
    !categorias.every(categoria => {
      const itens = comorbidades[categoria];

      return Array.isArray(itens) &&
        itens.length > 0 &&
        (!itens.some(item => item?.valor === 'nenhum') || itens.length === 1) &&
        itens.every(item =>
          item &&
          typeof item.valor === 'string' &&
          item.valor.trim() &&
          (!['outro', 'outros'].includes(item.valor) ||
            (typeof item.outroTexto === 'string' && item.outroTexto.trim()))
        );
    })
  ) {
    return res.status(400).json({
      message: 'Preencha todas as informações obrigatórias da matrícula.'
    });
  }

  if (segundaOpcaoTurma && segundaOpcaoTurma === turmaHorario) {
    return res.status(400).json({
      message: 'Selecione opções de turma diferentes.'
    });
  }

  let turmaHorarioFinal = turmaHorario;
  let segundaOpcaoUtilizada = false;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [usuarios] = await connection.execute(
      "SELECT id, nome_completo, email, cpf, sexo, telefone, DATE_FORMAT(data_nascimento, '%Y-%m-%d') AS nascimento, score_fagestrom, data_fagerstrom FROM usuarios WHERE id = ? FOR UPDATE",
      [userId]
    );

    if (!usuarios.length) {
      await connection.rollback();
      return res.status(404).json({
        message: 'Usuário não encontrado.'
      });
    }

    const perfil = usuarios[0];

    if (
      !String(perfil.nome_completo || '').trim() ||
      !String(perfil.email || '').trim() ||
      !String(perfil.sexo || '').trim() ||
      String(perfil.cpf || '').replace(/\D/g, '').length !== 11 ||
      String(perfil.telefone || '').replace(/\D/g, '').length !== 11 ||
      !perfil.nascimento ||
      perfil.nascimento < '1900-01-01' ||
      new Date(perfil.nascimento) > new Date()
    ) {
      await connection.rollback();

      return res.status(400).json({
        message: 'Complete seu perfil antes de realizar a matrícula.'
      });
    }

    if (
      !perfil.data_fagerstrom ||
      perfil.score_fagestrom === null ||
      Number(perfil.score_fagestrom) !== scoreFagestrom
    ) {
      await connection.rollback();

      return res.status(400).json({
        message: 'Realize ou atualize seu teste de Fagerström.'
      });
    }

    const [matriculas] = await connection.execute(
      `SELECT id, status, upa_nome, turma_horario
       FROM matriculas
       WHERE usuario_id = ?
         AND status IN ('em_espera', 'matriculado')
       FOR UPDATE`,
      [userId]
    );

    if (matriculas.length) {
      await connection.rollback();
      return res.status(409).json({
        message: 'Você já possui uma matrícula ativa ou em espera.',
        hasActiveEnrollment: true,
        enrollment: matriculas[0]
      });
    }

    const [acompanhamentos] = await connection.execute(
      `SELECT id, status
       FROM acompanhamentos
       WHERE usuario_id = ?
         AND status IN ('em_tratamento', 'pos_tratamento')
       FOR UPDATE`,
      [userId]
    );

    if (acompanhamentos.length) {
      await connection.rollback();
      return res.status(409).json({
        message: 'Você possui um acompanhamento em andamento. Entre em contato com sua unidade de saúde.',
        hasActiveFollowUp: true
      });
    }

    const [upas] = await connection.execute(
      'SELECT nome FROM upas WHERE id = ?',
      [upaId]
    );

    if (!upas.length) {
      await connection.rollback();
      return res.status(404).json({
        message: 'Unidade de saúde não encontrada.'
      });
    }

    upaNome = upas[0].nome;

    const [turmasDisponiveis] = await connection.execute(
      `SELECT id
       FROM turmas
       WHERE upa_id = ?
         AND vagas_ocupadas < vagas_totais
       ORDER BY id
       FOR UPDATE`,
      [upaId]
    );

    if (turmasDisponiveis.length > 1 && !segundaOpcaoTurma) {
      await connection.rollback();

      return res.status(400).json({
        message: 'Selecione também uma segunda opção de turma.'
      });
    }

    const buscarTurma = async (horario) => {
      const [turmas] = await connection.execute(
        `SELECT id, vagas_totais, vagas_ocupadas
         FROM turmas
         WHERE upa_id = ?
           AND CONCAT(dia_semana, ' - ', horario) = ?
         FOR UPDATE`,
        [upaId, horario]
      );

      if (turmas.length !== 1) return null;

      return turmas[0];
    };

    let turma = await buscarTurma(turmaHorario);

    if (segundaOpcaoTurma) {
      const segundaTurma = await buscarTurma(segundaOpcaoTurma);

      if (!segundaTurma) {
        await connection.rollback();
        return res.status(400).json({
          message: 'Segunda opção de turma inválida.'
        });
      }

      if (!turma || turma.vagas_ocupadas >= turma.vagas_totais) {
        turma = segundaTurma;
        turmaHorarioFinal = segundaOpcaoTurma;
        segundaOpcaoUtilizada = true;
      }
    }

    if (!turma || turma.vagas_ocupadas >= turma.vagas_totais) {
      await connection.rollback();
      return res.status(409).json({
        message: 'Não há vagas disponíveis nas turmas selecionadas.'
      });
    }

    let comorbidadesJson = '{}';

    if (comorbidades) {
      comorbidadesJson = typeof comorbidades === 'string'
        ? JSON.stringify(JSON.parse(comorbidades))
        : JSON.stringify(comorbidades);
    }

    [resultado] = await connection.execute(
      `INSERT INTO matriculas
       (usuario_id, upa_id, upa_nome, turma_horario,
        segunda_opcao_turma, escolaridade, score_fagestrom,
        medicamento, comorbidades, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'em_espera')`,
      [
        userId,
        upaId,
        upaNome,
        turmaHorarioFinal,
        segundaOpcaoTurma || null,
        escolaridade,
        scoreFagestrom,
        medicamento,
        comorbidadesJson
      ]
    );

    await connection.commit();
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao criar matrícula:', error.code || error.name);

    return res.status(500).json({
      message: 'Não foi possível realizar a matrícula.'
    });
  } finally {
    if (connection) connection.release();
  }

  let mensagem = 'Sua matrícula foi realizada com sucesso! Você está na lista de espera.';

  if (segundaOpcaoUtilizada) {
    mensagem = `Sua primeira opção estava indisponível. Você foi alocado na segunda opção (${turmaHorarioFinal}). ${mensagem}`;
  }

  try {
    await notificacaoController.criarNotificacao(
      userId,
      segundaOpcaoUtilizada
        ? 'Matrícula Realizada (Segunda Opção)'
        : 'Matrícula Realizada',
      mensagem + `\n\nUPA: ${upaNome}\nTurma: ${turmaHorarioFinal}\n\nAguarde contato da UPA para confirmação.`,
      'matricula',
      '/my-enrollments'
    );
  } catch (error) {
    console.error('Erro ao enviar notificação:', error.code || error.name);
  }

  return res.status(201).json({
    message: mensagem,
    enrollmentId: resultado.insertId,
    status: 'em_espera',
    turmaAlocada: turmaHorarioFinal,
    segundaOpcaoUtilizada
  });
};

exports.verificarMatriculaAtiva = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  try {
    const userId = req.userId;

    const [matriculas] = await pool.execute(
      `SELECT id, status, upa_nome, turma_horario
       FROM matriculas
       WHERE usuario_id = ?
         AND status IN ('em_espera', 'matriculado')
         AND data_encerramento IS NULL
       ORDER BY created_at DESC, id DESC`,
      [userId]
    );

    const [acompanhamentos] = await pool.execute(
      `SELECT a.id, a.status, a.matricula_id, a.upa_id,
              a.turma_concluida_id, a.data_inicio,
              a.data_inicio_pos_tratamento,
              u.nome AS upa_nome
       FROM acompanhamentos a
       INNER JOIN upas u ON u.id = a.upa_id
       WHERE a.usuario_id = ?
         AND a.status IN ('em_tratamento', 'pos_tratamento')
       ORDER BY a.data_inicio DESC, a.id DESC`,
      [userId]
    );

    const matricula = matriculas[0] || null;
    const acompanhamento = acompanhamentos[0] || null;

    const posTratamento = acompanhamentos.some(
      item => item.status === 'pos_tratamento'
    );

    res.set('Cache-Control', 'no-store');

    return res.json({
      hasActiveEnrollment: matriculas.length > 0,
      enrollment: matricula,
      hasActiveFollowUp: acompanhamentos.length > 0,
      hasPostTreatment: posTratamento,
      canEnroll: matriculas.length === 0 && acompanhamentos.length === 0,
      acompanhamento,
      acompanhamentos
    });
  } catch (error) {
    console.error('Erro ao verificar matrícula:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível verificar o acompanhamento.'
    });
  }
};

exports.getUserEnrollments = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  try {
    const userId = req.userId;

    const [matriculas] = await pool.execute(
      `SELECT
         m.*,
         u.endereco AS upa_endereco,
         u.cidade AS upa_cidade,
         u.telefone AS upa_telefone,
         u.cep AS upa_cep,
         CASE
           WHEN ac.id IS NOT NULL THEN 'concluida'
           ELSE 'matricula'
         END AS tipo,
         m.status AS status_display,
         ac.percentual_presenca,
         ac.total_presencas,
         ac.total_faltas,
         ac.evolucao,
         tc.tipo_encerramento,
         a.id AS acompanhamento_id,
         a.status AS status_acompanhamento,
         a.data_inicio_pos_tratamento,
         a.data_encerramento AS data_encerramento_acompanhamento,
         COALESCE(m.motivo_cancelamento, a.motivo_encerramento) AS motivo_encerramento,
         a.enfermeiro_encerramento_id
       FROM matriculas m
       INNER JOIN upas u ON u.id = m.upa_id
       LEFT JOIN alunos_concluidos ac ON ac.matricula_id = m.id
       LEFT JOIN turmas_concluidas tc ON tc.id = m.turma_concluida_id
       LEFT JOIN acompanhamentos a ON a.matricula_id = m.id
       WHERE m.usuario_id = ?
       ORDER BY m.created_at DESC`,
      [userId]
    );

    const [historicas] = await pool.execute(
      `SELECT
         ac.id,
         ac.usuario_id,
         tc.upa_id,
         tc.upa_nome,
         tc.turma_horario,
         CASE
           WHEN tc.tipo_encerramento = 'cancelada' THEN 'cancelada'
           ELSE 'concluida'
         END AS status,
         CASE
           WHEN tc.tipo_encerramento = 'cancelada' THEN 'cancelada'
           ELSE 'concluida'
         END AS status_display,
         ac.created_at,
         ac.percentual_presenca,
         ac.total_presencas,
         ac.total_faltas,
         ac.evolucao,
         'concluida' AS tipo,
         tc.tipo_encerramento,
         tc.id AS turma_concluida_id,
         NULL AS acompanhamento_id,
         NULL AS status_acompanhamento,
         NULL AS motivo_encerramento,
         NULL AS enfermeiro_encerramento_id,
         1 AS registro_legado
       FROM alunos_concluidos ac
       INNER JOIN turmas_concluidas tc
         ON tc.id = ac.turma_concluida_id
       WHERE ac.usuario_id = ?
         AND ac.matricula_id IS NULL
       ORDER BY ac.created_at DESC`,
      [userId]
    );

    const todasMatriculas = [...matriculas, ...historicas];

    todasMatriculas.sort(
      (a, b) => new Date(b.created_at) - new Date(a.created_at)
    );

    res.set('Cache-Control', 'no-store');

    return res.json({
      success: true,
      data: todasMatriculas,
      count: todasMatriculas.length
    });
  } catch (error) {
    console.error('Erro ao listar matrículas:', error.code || error.name);

    return res.status(500).json({
      success: false,
      message: 'Não foi possível consultar as matrículas.'
    });
  }
};

exports.getCronograma = async (req, res) => {
  const paciente =
    req.userTable === 'usuarios' &&
    req.userTipo === 'comum';

  const enfermeira =
    req.userTipo === 'enfermeira' &&
    Number.isSafeInteger(Number(req.userUpaId)) &&
    Number(req.userUpaId) > 0;

  if (!paciente && !enfermeira) {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const campoVinculo = enfermeira ? 'upa_id' : 'usuario_id';
  const vinculoId = enfermeira ? Number(req.userUpaId) : req.userId;

  const matriculaId = Number(req.params.matriculaId);

  if (!Number.isSafeInteger(matriculaId) || matriculaId <= 0) {
    return res.status(400).json({ error: 'Matrícula inválida.' });
  }

  try {
    const [matriculas] = await pool.execute(
      `SELECT id, upa_id, turma_horario, status,
              turma_concluida_id, data_encerramento
       FROM matriculas
       WHERE id = ? AND ${campoVinculo} = ?`,
      [matriculaId, vinculoId]
    );

    if (!matriculas.length) {
      return res.status(404).json({
        error: 'Matrícula não encontrada.'
      });
    }

    const matricula = matriculas[0];

    const arquivado = matricula.turma_concluida_id !== null;

    const ativo = ['em_espera', 'matriculado'].includes(matricula.status) &&
      !matricula.data_encerramento;

    let aulas = [];

    if (arquivado) {
      [aulas] = await pool.execute(
        `SELECT c.*,
                DATE_FORMAT(c.data, '%d/%m/%Y') AS data_formatada,
                DATE_FORMAT(c.data, '%Y-%m-%d') AS data_iso
         FROM cronograma c
         WHERE c.turma_concluida_id = ?
         ORDER BY c.numero_aula ASC`,
        [matricula.turma_concluida_id]
      );
    } else if (ativo) {
      [aulas] = await pool.execute(
        `SELECT c.*,
                DATE_FORMAT(c.data, '%d/%m/%Y') AS data_formatada,
                DATE_FORMAT(c.data, '%Y-%m-%d') AS data_iso
         FROM cronograma c
         INNER JOIN turmas t ON t.id = c.turma_id
         WHERE t.upa_id = ?
           AND CONCAT(t.dia_semana, ' - ', t.horario) = ?
           AND c.turma_concluida_id IS NULL
         ORDER BY c.numero_aula ASC`,
        [matricula.upa_id, matricula.turma_horario]
      );
    }

    const hoje = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'America/Sao_Paulo',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit'
    }).formatToParts(new Date());

    const partes = Object.fromEntries(
      hoje.map(parte => [parte.type, parte.value])
    );

    const dataHoje = `${partes.year}-${partes.month}-${partes.day}`;

    const proxima = ativo && !arquivado
      ? aulas
          .filter(aula => aula.data_iso >= dataHoje)
          .sort((a, b) =>
            a.data_iso.localeCompare(b.data_iso) ||
            a.numero_aula - b.numero_aula
          )[0]
      : null;

    const aulasFormatadas = aulas.map(aula => ({
      numero: aula.numero_aula,
      data: aula.data,
      data_formatada: aula.data_formatada,
      horario: aula.horario,
      mes: aula.mes
    }));

    res.set('Cache-Control', 'no-store');

    return res.json({
      aulas: aulasFormatadas,
      total_aulas: aulas.length,
      data_inicio: aulas.length ? aulas[0].data_formatada : '',
      turma: matricula.turma_horario,
      arquivado,
      status_matricula: matricula.status,
      proxima_aula: proxima ? {
        data_formatada: proxima.data_formatada,
        horario: proxima.horario,
        numero: proxima.numero_aula
      } : null
    });
  } catch (error) {
    console.error('Erro ao consultar cronograma:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível consultar o cronograma.'
    });
  }
};

exports.updateEnrollmentStatus = async (req, res) => {
  req.body = {
    matriculaId: req.params.enrollmentId,
    status: req.body.status,
    turmaEscolhida: req.body.turmaHorario
  };

  return require('./matriculaController').atualizarStatusMatricula(req, res);
};

exports.getMinhasPresencas = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  try {
    const [matriculas] = await pool.execute(
      `SELECT m.id, m.status, m.turma_concluida_id,
              a.status AS status_acompanhamento
       FROM matriculas m
       LEFT JOIN acompanhamentos a ON a.matricula_id = m.id
       WHERE m.usuario_id = ?
         AND (
           (m.status = 'matriculado' AND m.data_encerramento IS NULL)
           OR a.status = 'pos_tratamento'
           OR EXISTS (
             SELECT 1 FROM presencas p
             WHERE p.matricula_id = m.id
           )
         )
       ORDER BY
         CASE
           WHEN m.status = 'matriculado'
             AND m.data_encerramento IS NULL THEN 1
           WHEN a.status = 'pos_tratamento' THEN 2
           ELSE 3
         END,
         m.created_at DESC,
         m.id DESC
       LIMIT 1`,
      [req.userId]
    );

    res.set('Cache-Control', 'no-store');

    if (!matriculas.length) {
      return res.json({
        matricula_id: null,
        presencas: [],
        estatisticas: {
          presentes: 0,
          faltas: 0,
          justificadas: 0,
          total: 0,
          percentual: '0'
        },
        mensagem: 'Nenhum histórico de frequência disponível.'
      });
    }

    const matricula = matriculas[0];

    const [presencas] = await pool.execute(
      `SELECT data, status, observacoes
       FROM presencas
       WHERE matricula_id = ?
       ORDER BY data DESC`,
      [matricula.id]
    );

    const presentes = presencas.filter(
      p => p.status === 'presente'
    ).length;

    const faltas = presencas.filter(
      p => p.status === 'falta'
    ).length;

    const justificadas = presencas.filter(
      p => p.status === 'justificada'
    ).length;

    const total = presencas.length;

    const percentual = total
      ? ((presentes / total) * 100).toFixed(1)
      : '0';

    return res.json({
      matricula_id: matricula.id,
      status_matricula: matricula.status,
      status_acompanhamento: matricula.status_acompanhamento,
      arquivado: matricula.turma_concluida_id !== null,
      presencas,
      estatisticas: {
        presentes,
        faltas,
        justificadas,
        total,
        percentual
      }
    });
  } catch (error) {
    console.error('Erro ao consultar frequência:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível consultar a frequência.'
    });
  }
};

exports.getMinhasPresencasPorMatricula = async (req, res) => {
  try {
    if (req.userTipo !== 'comum' || req.userTable !== 'usuarios') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }

    const [usuarios] = await pool.execute(
      'SELECT id FROM usuarios WHERE id = ? AND COALESCE(is_admin, 0) = 0',
      [req.userId]
    );

    if (usuarios.length === 0) {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }
    const { matriculaId } = req.params;
    const usuarioId = req.userId || req.user?.id;
    
    const [matricula] = await pool.query(
      'SELECT id FROM matriculas WHERE id = ? AND usuario_id = ?',
      [matriculaId, usuarioId]
    );
    
    if (matricula.length === 0) {
      return res.status(404).json({ error: 'Matrícula não encontrada' });
    }
    
    const [presencas] = await pool.query(
      `SELECT p.data, p.status, p.observacoes
       FROM presencas p
       WHERE p.matricula_id = ?
       ORDER BY p.data DESC`,
      [matriculaId]
    );
    
    let presentes = 0;
    let faltas = 0;
    let justificadas = 0;
    
    for (let p of presencas) {
      if (p.status === 'presente') presentes++;
      else if (p.status === 'falta') faltas++;
      else if (p.status === 'justificada') justificadas++;
    }
    
    const total = presencas.length;
    const percentual = total > 0 ? ((presentes / total) * 100).toFixed(1) : '0';
    
    res.json({
      presencas,
      estatisticas: {
        presentes,
        faltas,
        justificadas,
        total,
        percentual
      }
    });
  } catch (error) {
    console.error("Falha no controller de matriculas:", error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.cancelEnrollment = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({ message: 'Acesso não autorizado.' });
  }

  const enrollmentId = Number(req.params.enrollmentId);
  const userId = req.userId;

  if (!Number.isSafeInteger(enrollmentId) || enrollmentId <= 0) {
    return res.status(400).json({ message: 'Matrícula inválida.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [matriculas] = await connection.execute(
      `SELECT * FROM matriculas
       WHERE id = ? AND usuario_id = ?
       FOR UPDATE`,
      [enrollmentId, userId]
    );

    if (!matriculas.length) {
      await connection.rollback();
      return res.status(404).json({ message: 'Matrícula não encontrada.' });
    }

    const matricula = matriculas[0];

    if (matricula.data_encerramento ||
        matricula.turma_concluida_id ||
        !['em_espera', 'matriculado'].includes(matricula.status)) {
      await connection.rollback();
      return res.status(409).json({
        message: 'Esta matrícula não pode mais ser cancelada.'
      });
    }

    if (matricula.status === 'matriculado') {
      const [turmas] = await connection.execute(
        `SELECT id FROM turmas
         WHERE upa_id = ?
         AND CONCAT(dia_semana, ' - ', horario) = ?
         FOR UPDATE`,
        [matricula.upa_id, matricula.turma_horario]
      );

      if (turmas.length !== 1) {
        await connection.rollback();
        return res.status(409).json({
          message: 'Não foi possível identificar a turma da matrícula.'
        });
      }

      await connection.execute(
        `UPDATE turmas
         SET vagas_ocupadas = GREATEST(vagas_ocupadas - 1, 0)
         WHERE id = ?`,
        [turmas[0].id]
      );

      const acompanhamentoService = require('../services/acompanhamentoService');

      const acompanhamentoId = await acompanhamentoService.iniciarCancelamento(
        connection,
        matricula
      );

      await connection.execute(
        `UPDATE acompanhamentos
         SET status = 'interrompido',
             data_encerramento = CURDATE(),
             motivo_encerramento = ?,
             updated_at = NOW()
         WHERE id = ? AND status = 'em_tratamento'`,
        ['Matrícula cancelada pelo próprio paciente.', acompanhamentoId]
      );
    }

    const [responsaveis] = await connection.execute(
      'SELECT nome_completo FROM usuarios WHERE id = ?',
      [userId]
    );

    if (!responsaveis.length) {
      throw new Error('Responsavel pelo cancelamento nao encontrado.');
    }

    await connection.execute(
      `UPDATE matriculas
       SET status = 'cancelada',
           data_encerramento = NOW(),
           cancelado_por_id = ?,
           cancelado_por_tipo = 'paciente',
           cancelado_por_nome = ?,
           motivo_cancelamento = ?
       WHERE id = ?`,
      [
        userId,
        responsaveis[0].nome_completo,
        'Matr\u00edcula cancelada pelo pr\u00f3prio paciente.',
        enrollmentId
      ]
    );

    await connection.commit();

    return res.json({
      success: true,
      message: 'Matrícula cancelada com sucesso.',
      status: 'cancelada'
    });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao cancelar matrícula:', error.code || error.name);

    return res.status(500).json({
      message: 'Não foi possível cancelar a matrícula.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.updateEnrollmentData = async (req, res) => {
  if (req.userTable !== 'usuarios' || req.userTipo === 'admin') {
    return res.status(403).json({
      message: 'Acesso não autorizado.'
    });
  }

  const id = Number(req.params.enrollmentId);
  const userId = req.userId;
  const { escolaridade, medicamento, comorbidades } = req.body || {};

  const categorias = [
    'cancer',
    'cardiovascular',
    'metabolico',
    'psiquiatrico',
    'respiratorio'
  ];

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({
      message: 'Matrícula inválida.'
    });
  }

  if (
    !['Fundamental', 'Médio', 'Superior', 'Pós-graduação'].includes(escolaridade) ||
    typeof medicamento !== 'string' ||
    !medicamento.trim() ||
    medicamento.trim().length > 255 ||
    !comorbidades ||
    typeof comorbidades !== 'object' ||
    Array.isArray(comorbidades) ||
    !categorias.every(categoria => {
      const itens = comorbidades[categoria];

      return Array.isArray(itens) &&
        itens.length > 0 &&
        itens.length <= 30 &&
        (!itens.some(item => item?.valor === 'nenhum') || itens.length === 1) &&
        itens.every(item =>
          item &&
          typeof item.valor === 'string' &&
          item.valor.trim() &&
          item.valor.length <= 100 &&
          (!['outro', 'outros'].includes(item.valor) ||
            (typeof item.outroTexto === 'string' &&
              item.outroTexto.trim() &&
              item.outroTexto.trim().length <= 500))
        ) &&
        new Set(itens.map(item => item.valor)).size === itens.length;
    })
  ) {
    return res.status(400).json({
      message: 'Preencha todas as informações obrigatórias.'
    });
  }

  const dados = {};

  for (const categoria of categorias) {
    dados[categoria] = comorbidades[categoria].map(item => ({
      valor: item.valor.trim(),
      outroTexto: ['outro', 'outros'].includes(item.valor)
        ? item.outroTexto.trim()
        : null
    }));
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [matriculas] = await connection.execute(
      `SELECT id, status, data_encerramento, turma_concluida_id
       FROM matriculas
       WHERE id = ? AND usuario_id = ?
       FOR UPDATE`,
      [id, userId]
    );

    if (!matriculas.length) {
      await connection.rollback();

      return res.status(404).json({
        message: 'Matrícula não encontrada.'
      });
    }

    const matricula = matriculas[0];

    if (
      matricula.data_encerramento ||
      matricula.turma_concluida_id ||
      !['em_espera', 'matriculado'].includes(matricula.status)
    ) {
      await connection.rollback();

      return res.status(409).json({
        message: 'Esta matrícula não pode mais ser editada.'
      });
    }

    await connection.execute(
      `UPDATE matriculas
       SET escolaridade = ?, medicamento = ?, comorbidades = ?
       WHERE id = ? AND usuario_id = ?`,
      [escolaridade, medicamento.trim(), JSON.stringify(dados), id, userId]
    );

    await connection.commit();

    return res.json({
      success: true,
      message: 'Dados da matrícula atualizados com sucesso.'
    });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao atualizar dados da matrícula:', error);

    return res.status(500).json({
      message: 'Não foi possível atualizar os dados da matrícula.'
    });
  } finally {
    if (connection) connection.release();
  }
};

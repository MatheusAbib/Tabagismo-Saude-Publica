const acompanhamentoService = require('../services/acompanhamentoService');
const pool = require('../config/database');
const notificacaoController = require('./notificacaoController');



exports.getMinhaUPA = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso nao autorizado.' });
    }

    const [upas] = await pool.execute(
      `SELECT u.id, u.nome
       FROM upas u
       INNER JOIN enfermeiros e ON e.upa_id = u.id
       WHERE e.id = ?`,
      [req.userId]
    );

    res.set('Cache-Control', 'no-store');
    res.json({ upa: upas[0] || null });
  } catch (error) {
    console.error('Erro ao consultar UPA:', error.code);
    res.status(500).json({ error: 'Erro ao consultar UPA.' });
  }
};

exports.getUsuarioDetalhes = async (req, res) => {
  try {
    res.set('Cache-Control', 'no-store, private');

    if (req.userTipo !== 'enfermeira' ||
        req.userTable !== 'enfermeiros') {
      return res.status(403).json({
        error: 'Acesso não autorizado.'
      });
    }

    const usuarioId = Number(req.params.id);

    if (!Number.isSafeInteger(usuarioId) || usuarioId <= 0) {
      return res.status(400).json({
        error: 'Usuário inválido.'
      });
    }

    const [profissionais] = await pool.execute(
      `SELECT upa_id
       FROM enfermeiros
       WHERE id = ?
         AND tipo_usuario = 'enfermeira'
         AND upa_id IS NOT NULL`,
      [req.userId]
    );

    if (!profissionais.length) {
      return res.status(403).json({
        error: 'Profissional sem unidade vinculada.'
      });
    }

    const upaId = profissionais[0].upa_id;

    const [acompanhamentos] = await pool.execute(
      `SELECT
         a.id,
         a.usuario_id,
         a.upa_id,
         a.matricula_id,
         a.turma_concluida_id,
         a.status,
         a.origem_data_inicio,
         DATE_FORMAT(a.data_inicio, '%Y-%m-%d') AS data_inicio,
         DATE_FORMAT(
           a.data_inicio_pos_tratamento,
           '%Y-%m-%d'
         ) AS data_inicio_pos_tratamento,
         DATE_FORMAT(
           a.data_encerramento,
           '%Y-%m-%d'
         ) AS data_encerramento,
         a.motivo_encerramento,
         a.enfermeiro_encerramento_id,
         e.nome_completo AS enfermeiro_encerramento_nome
       FROM acompanhamentos a
       LEFT JOIN enfermeiros e
         ON e.id = a.enfermeiro_encerramento_id
       WHERE a.usuario_id = ?
         AND a.upa_id = ?
       ORDER BY
         CASE
           WHEN a.status IN ('em_tratamento', 'pos_tratamento')
             AND a.data_encerramento IS NULL THEN 0
           ELSE 1
         END,
         a.id DESC`,
      [usuarioId, upaId]
    );

    const acompanhamento = acompanhamentos[0] || null;

    const [matriculas] = await pool.execute(
      `SELECT
         m.id,
         m.upa_id,
         m.upa_nome,
         m.turma_horario,
         m.segunda_opcao_turma,
         m.status,
         m.escolaridade,
         m.score_fagestrom,
         m.medicamento,
         m.comorbidades,
         m.created_at,
         m.turma_concluida_id,
         m.data_encerramento,
         m.cancelado_por_id,
         m.cancelado_por_tipo,
         m.cancelado_por_nome,
         m.motivo_cancelamento
       FROM matriculas m
       WHERE m.usuario_id = ?
         AND m.upa_id = ?
       ORDER BY
         CASE
           WHEN m.id = ? THEN 0
           WHEN m.status = 'matriculado'
             AND m.data_encerramento IS NULL THEN 1
           WHEN m.status = 'em_espera'
             AND m.data_encerramento IS NULL THEN 2
           ELSE 3
         END,
         m.created_at DESC,
         m.id DESC`,
      [
        usuarioId,
        upaId,
        acompanhamento?.matricula_id || null
      ]
    );

    if (!acompanhamentos.length && !matriculas.length) {
      const [historico] = await pool.execute(
        `SELECT ac.id
         FROM alunos_concluidos ac
         INNER JOIN turmas_concluidas tc
           ON tc.id = ac.turma_concluida_id
         WHERE ac.usuario_id = ?
           AND tc.upa_id = ?
         LIMIT 1`,
        [usuarioId, upaId]
      );

      if (!historico.length) {
        return res.status(404).json({
          error: 'Paciente não encontrado nesta unidade.'
        });
      }
    }

    const [usuarios] = await pool.execute(
      `SELECT id, nome_completo, sexo,
              DATE_FORMAT(
                data_nascimento,
                '%Y-%m-%d'
              ) AS data_nascimento,
              idade, email, cpf, telefone, score_fagestrom,
              data_fagerstrom, stop_date, target_days,
              cigarros_por_dia, valor_carteira, is_admin,
              created_at
       FROM usuarios
       WHERE id = ?`,
      [usuarioId]
    );

    if (!usuarios.length) {
      return res.status(404).json({
        error: 'Paciente não encontrado.'
      });
    }

    const [sintomas] = await pool.execute(
      `SELECT s.data, s.ansiedade, s.irritabilidade,
              s.insonia, s.fome, s.dificuldade_concentracao,
              s.vontade_fumar
       FROM sintomas_diarios s
       WHERE s.usuario_id = ?
         AND (
           EXISTS (
             SELECT 1
             FROM acompanhamentos a
             WHERE a.usuario_id = s.usuario_id
               AND a.upa_id = ?
               AND a.data_inicio IS NOT NULL
               AND DATE(s.data) >= DATE(a.data_inicio)
               AND (
                 a.data_encerramento IS NULL
                 OR DATE(s.data) <= DATE(a.data_encerramento)
               )
           )
           OR EXISTS (
             SELECT 1
             FROM matriculas m
             WHERE m.usuario_id = s.usuario_id
               AND m.upa_id = ?
               AND m.status IN (
                 'em_espera',
                 'matriculado',
                 'concluida',
                 'cancelada'
               )
               AND DATE(s.data) >= DATE(m.created_at)
               AND (
                 m.data_encerramento IS NULL
                 OR DATE(s.data) <= DATE(m.data_encerramento)
               )
           )
         )
       ORDER BY s.data DESC
       LIMIT 30`,
      [usuarioId, upaId, upaId]
    );


    const [turmasConcluidas] = await pool.execute(
      `SELECT
         tc.id,
         tc.turma_horario,
         tc.tipo_encerramento,
         DATE_FORMAT(tc.data_inicio, '%Y-%m-%d') AS data_inicio,
         DATE_FORMAT(tc.data_fim, '%Y-%m-%d') AS data_fim,
         ac.matricula_id,
         ac.percentual_presenca,
         ac.total_presencas,
         ac.total_faltas
       FROM alunos_concluidos ac
       INNER JOIN turmas_concluidas tc
         ON tc.id = ac.turma_concluida_id
       WHERE ac.usuario_id = ?
         AND tc.upa_id = ?
       ORDER BY tc.data_fim DESC, tc.id DESC`,
      [usuarioId, upaId]
    );

    const acompanhamentoAtivo = acompanhamento !== null &&
      acompanhamento.data_encerramento === null &&
      ['em_tratamento', 'pos_tratamento'].includes(
        acompanhamento.status
      );

    return res.json({
      usuario: usuarios[0],
      sintomas,
      matricula: matriculas[0] || null,
      matriculas,
      acompanhamento,
      acompanhamentos,
      turmas_concluidas: turmasConcluidas,
      status_acompanhamento: acompanhamento?.status || null,
      permissoes: {
        registrar_atendimento: acompanhamentoAtivo,
        encerrar_acompanhamento: acompanhamentoAtivo &&
          acompanhamento.status === 'pos_tratamento'
      }
    });
  } catch (error) {
    console.error(
      'Erro ao consultar ficha:',
      error.code || error.name
    );

    return res.status(500).json({
      error: 'Erro ao consultar ficha do paciente.'
    });
  }
};

exports.getUsuariosEmEspera = async (req, res) => {
  try {
    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id, (SELECT nome FROM upas WHERE id = upa_id) as upa_nome FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ usuarios: [], upa_nome: null });
    }

    const upaId = enfermeira[0].upa_id;
    const upaNome = enfermeira[0].upa_nome;

    const [usuarios] = await pool.execute(
      `SELECT m.id as matricula_id, m.usuario_id, m.upa_nome, m.turma_horario,
              m.segunda_opcao_turma, m.status, m.created_at, m.escolaridade,
              m.score_fagestrom, m.medicamento, m.comorbidades,
              u.nome_completo, u.email, u.telefone, u.cpf
       FROM matriculas m
       JOIN usuarios u ON m.usuario_id = u.id
       WHERE m.upa_id = ? AND m.status = 'em_espera'
       ORDER BY m.created_at ASC`,
      [upaId]
    );

    res.json({ usuarios, upa_nome: upaNome });
  } catch (error) {
    console.error('Erro ao buscar usuários em espera:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.atualizarStatusMatricula = require('./matriculaController').atualizarStatusMatricula;

exports.getDashboardStats = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }

    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ? AND tipo_usuario = "enfermeira"',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.status(403).json({ error: 'Profissional sem unidade vinculada.' });
    }

    const upaId = enfermeira[0].upa_id;

    const [totalUsuarios] = await pool.execute(
      'SELECT COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ?',
      [upaId]
    );

    const [totalEmEspera] = await pool.execute(
      'SELECT COUNT(*) as total FROM matriculas WHERE upa_id = ? AND status = "em_espera" AND data_encerramento IS NULL',
      [upaId]
    );

    const [totalMatriculados] = await pool.execute(
      'SELECT COUNT(*) as total FROM matriculas WHERE upa_id = ? AND status = "matriculado" AND data_encerramento IS NULL',
      [upaId]
    );

    const [totalCancelados] = await pool.execute(
      'SELECT COUNT(*) as total FROM matriculas WHERE upa_id = ? AND status = "cancelada"',
      [upaId]
    );

    const [maiores18] = await pool.execute(
      'SELECT COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ? AND u.idade >= 18',
      [upaId]
    );

    const [menores18] = await pool.execute(
      'SELECT COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ? AND u.idade < 18',
      [upaId]
    );

    const [usuariosComCancer] = await pool.execute(
      'SELECT COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ? AND m.comorbidades LIKE "%cancer%" AND m.comorbidades NOT LIKE "%nenhum%"',
      [upaId]
    );

    const [usuariosComCardiovascular] = await pool.execute(
      'SELECT COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ? AND m.comorbidades LIKE "%cardiovascular%" AND m.comorbidades NOT LIKE "%nenhum%"',
      [upaId]
    );

    const [mediaScoreFagestrom] = await pool.execute(
      'SELECT AVG(m.score_fagestrom) as media FROM matriculas m WHERE m.upa_id = ?',
      [upaId]
    );

    const [distribuicaoSexo] = await pool.execute(
      'SELECT u.sexo, COUNT(DISTINCT u.id) as total FROM usuarios u INNER JOIN matriculas m ON u.id = m.usuario_id WHERE m.upa_id = ? GROUP BY u.sexo',
      [upaId]
    );

    const [distribuicaoEscolaridade] = await pool.execute(
      'SELECT m.escolaridade, COUNT(*) as total FROM matriculas m WHERE m.upa_id = ? GROUP BY m.escolaridade',
      [upaId]
    );

    const [usuariosPorMes] = await pool.execute(
      'SELECT DATE_FORMAT(m.created_at, "%Y-%m") as mes, COUNT(*) as total FROM matriculas m WHERE m.upa_id = ? GROUP BY DATE_FORMAT(m.created_at, "%Y-%m") ORDER BY mes DESC LIMIT 6',
      [upaId]
    );

    const [matriculasPorAno] = await pool.execute('SELECT YEAR(created_at) AS ano, COUNT(*) AS total FROM matriculas WHERE upa_id = ? GROUP BY YEAR(created_at) ORDER BY ano DESC', [upaId]);
    const indicadoresAssistenciais = await require('../services/indicadoresService').obterIndicadores(upaId);
    const evolucaoClinica = await require('../services/evolucaoClinicaService').obterEvolucaoClinica(upaId);

    res.set('Cache-Control', 'no-store, private');

    res.json({
      indicadoresAssistenciais,
      relatorioClinico: await require('../services/relatorioClinicoService').obterRelatorio(upaId),
      evolucaoClinica,
      totalUsuarios: totalUsuarios[0].total,
      totalEmEspera: totalEmEspera[0].total,
      totalMatriculados: totalMatriculados[0].total,
      totalCancelados: totalCancelados[0].total,
      maiores18: maiores18[0].total,
      menores18: menores18[0].total,
      usuariosComCancer: usuariosComCancer[0].total,
      usuariosComCardiovascular: usuariosComCardiovascular[0].total,
      mediaScoreFagestrom: mediaScoreFagestrom[0].media || 0,
      distribuicaoSexo: distribuicaoSexo,
      distribuicaoEscolaridade: distribuicaoEscolaridade,
      usuariosPorMes: usuariosPorMes,
      matriculasPorAno,
    });
  } catch (error) {
    console.error('Erro ao buscar estatísticas:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível consultar os indicadores.' });
  }
};

exports.registrarPresenca = async (req, res) => {
  const { matriculaId, data, status, observacoes } = req.body;

  return salvarPresencasProtegidas(req, res, data, [
    { matriculaId, status, observacao: observacoes }
  ], 'Presença registrada com sucesso.');
};

exports.getPresencasPorMatricula = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }

    const matriculaId = Number(req.params.matriculaId);

    if (!Number.isSafeInteger(matriculaId) || matriculaId <= 0) {
      return res.status(400).json({ error: 'Matrícula inválida.' });
    }

    const [matriculas] = await pool.execute(
      `SELECT m.id
       FROM matriculas m
       INNER JOIN enfermeiros e ON e.upa_id = m.upa_id
       WHERE m.id = ? AND e.id = ?`,
      [matriculaId, req.userId]
    );

    if (matriculas.length === 0) {
      return res.status(404).json({ error: 'Matrícula não encontrada.' });
    }

    const [presencas] = await pool.execute(
      `SELECT DATE_FORMAT(p.data, '%Y-%m-%d') AS data,
              p.status, p.observacoes
       FROM presencas p
       WHERE p.matricula_id = ?
       ORDER BY p.data DESC`,
      [matriculaId]
    );

    const presentes = presencas.filter(p => p.status === 'presente').length;
    const faltas = presencas.filter(p => p.status === 'falta').length;
    const justificadas = presencas.filter(p => p.status === 'justificada').length;
    const total = presencas.length;

    res.json({
      presencas,
      estatisticas: {
        presentes,
        faltas,
        justificadas,
        total,
        percentual: total > 0
          ? (presentes / total * 100).toFixed(1)
          : '0'
      }
    });
  } catch (error) {
    console.error('Erro ao buscar frequência:', error.code || error.name);
    res.status(500).json({ error: 'Erro ao consultar frequência.' });
  }
};

exports.encerrarTurma = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const upaId = Number(req.body.upaId);
  const { turmaHorario, tipoEncerramento } = req.body;
  const enfermeiraId = req.userId;
  const motivo = String(req.body.motivoEncerramento || '').trim();

  if (!Number.isSafeInteger(upaId) || upaId <= 0 ||
      typeof turmaHorario !== 'string' || !turmaHorario.trim() ||
      !['concluida', 'cancelada'].includes(tipoEncerramento)) {
    return res.status(400).json({ error: 'Dados inválidos.' });
  }

  if (tipoEncerramento === 'cancelada' && !motivo) {
    return res.status(400).json({
      error: 'Informe o motivo do cancelamento da turma.'
    });
  }

  let connection;
  let alunos = [];
  let turmaConcluidaId;
  let upaNome;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [enfermeiras] = await connection.execute(
      'SELECT upa_id, nome_completo FROM enfermeiros WHERE id = ? FOR UPDATE',
      [enfermeiraId]
    );

    if (!enfermeiras.length ||
        Number(enfermeiras[0].upa_id) !== upaId) {
      await connection.rollback();
      return res.status(403).json({
        error: 'Você não possui permissão para encerrar esta turma.'
      });
    }

    const [upas] = await connection.execute(
      'SELECT nome FROM upas WHERE id = ?',
      [upaId]
    );

    if (!upas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'UPA não encontrada.' });
    }

    upaNome = upas[0].nome;

    [alunos] = await connection.execute(
      `SELECT m.id AS matricula_id, m.usuario_id,
              m.upa_id, u.nome_completo, u.email, u.telefone
       FROM matriculas m
       INNER JOIN usuarios u ON u.id = m.usuario_id
       WHERE m.upa_id = ?
         AND m.turma_horario = ?
         AND m.status = 'matriculado'
         AND m.data_encerramento IS NULL
       ORDER BY m.id
       FOR UPDATE`,
      [upaId, turmaHorario]
    );

    if (!alunos.length) {
      await connection.rollback();
      return res.status(404).json({
        error: 'Nenhum paciente ativo nesta turma.'
      });
    }

    const [turmas] = await connection.execute(
      `SELECT id FROM turmas
       WHERE upa_id = ?
         AND CONCAT(dia_semana, ' - ', horario) = ?
       FOR UPDATE`,
      [upaId, turmaHorario]
    );

    if (turmas.length !== 1) {
      await connection.rollback();
      return res.status(409).json({
        error: 'Não foi possível identificar a turma.'
      });
    }

    let totalPresencas = 0;
    let totalAulas = 0;
    let dataInicio = null;

    for (const aluno of alunos) {
      const [stats] = await connection.execute(
        `SELECT
           COUNT(CASE WHEN status = 'presente' THEN 1 END) AS presentes,
           COUNT(*) AS total,
           DATE_FORMAT(MIN(data), '%Y-%m-%d') AS primeira_aula
         FROM presencas
         WHERE matricula_id = ?`,
        [aluno.matricula_id]
      );

      aluno.presentes = Number(stats[0].presentes || 0);
      aluno.total_aulas = Number(stats[0].total || 0);
      aluno.percentual = aluno.total_aulas
        ? Number((aluno.presentes / aluno.total_aulas * 100).toFixed(2))
        : 0;

      totalPresencas += aluno.presentes;
      totalAulas += aluno.total_aulas;

      const primeiraAula = stats[0].primeira_aula;

      if (primeiraAula && (!dataInicio || primeiraAula < dataInicio)) {
        dataInicio = primeiraAula;
      }
    }

    const percentualMedio = totalAulas
      ? Number((totalPresencas / totalAulas * 100).toFixed(2))
      : 0;

    const [resultado] = await connection.execute(
      `INSERT INTO turmas_concluidas
       (upa_id, upa_nome, turma_horario, data_inicio,
        data_fim, total_alunos, total_presencas,
        percentual_medio_presenca, tipo_encerramento,
        motivo_encerramento, enfermeiro_id)
       VALUES (?, ?, ?, COALESCE(?, CURDATE()), CURDATE(),
               ?, ?, ?, ?, ?, ?)`,
      [
        upaId, upaNome, turmaHorario, dataInicio,
        alunos.length, totalPresencas, percentualMedio,
        tipoEncerramento, motivo || null, enfermeiraId
      ]
    );

    turmaConcluidaId = resultado.insertId;

    await connection.execute(
      `UPDATE cronograma
       SET turma_concluida_id = ?
       WHERE turma_id = ?
         AND turma_concluida_id IS NULL`,
      [turmaConcluidaId, turmas[0].id]
    );

    const acompanhamentoService = require('../services/acompanhamentoService');

    for (const aluno of alunos) {
      const evolucao = await getEvolucaoAluno(
        aluno.matricula_id,
        connection
      );

      await connection.execute(
        `INSERT INTO alunos_concluidos
         (turma_concluida_id, usuario_id, nome_completo,
          email, telefone, percentual_presenca,
          total_presencas, total_faltas, evolucao, matricula_id)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          turmaConcluidaId,
          aluno.usuario_id,
          aluno.nome_completo,
          aluno.email,
          aluno.telefone,
          aluno.percentual,
          aluno.presentes,
          aluno.total_aulas - aluno.presentes,
          JSON.stringify(evolucao),
          aluno.matricula_id
        ]
      );

      let acompanhamentoId;

      if (tipoEncerramento === 'concluida') {
        acompanhamentoId = await acompanhamentoService.iniciarPosTratamento(
          connection,
          aluno.matricula_id,
          turmaConcluidaId
        );
      } else {
        acompanhamentoId = await acompanhamentoService.iniciar(
          connection,
          aluno.matricula_id
        );

        await connection.execute(
          `UPDATE acompanhamentos
           SET status = 'interrompido',
               turma_concluida_id = ?,
               data_encerramento = CURDATE(),
               enfermeiro_encerramento_id = ?,
               motivo_encerramento = ?,
               updated_at = NOW()
           WHERE id = ? AND status = 'em_tratamento'`,
          [
            turmaConcluidaId,
            enfermeiraId,
            motivo,
            acompanhamentoId
          ]
        );
      }

      await connection.execute(
        `UPDATE prontuario_registros
         SET acompanhamento_id = ?
         WHERE matricula_id = ?
           AND usuario_id = ?
           AND upa_id = ?
           AND acompanhamento_id IS NULL`,
        [
          acompanhamentoId,
          aluno.matricula_id,
          aluno.usuario_id,
          upaId
        ]
      );

      await connection.execute(
        `UPDATE matriculas
         SET status = ?,
             turma_concluida_id = ?,
             data_encerramento = NOW(),
             cancelado_por_id = ?,
             cancelado_por_tipo = ?,
             cancelado_por_nome = ?,
             motivo_cancelamento = ?
         WHERE id = ?`,
        [
          tipoEncerramento === 'concluida' ? 'concluida' : 'cancelada',
          turmaConcluidaId,
          tipoEncerramento === 'cancelada' ? enfermeiraId : null,
          tipoEncerramento === 'cancelada' ? 'enfermeiro' : null,
          tipoEncerramento === 'cancelada' ? enfermeiras[0].nome_completo : null,
          tipoEncerramento === 'cancelada' ? motivo : null,
          aluno.matricula_id
        ]
      );
    }

    await connection.execute(
      'UPDATE turmas SET vagas_ocupadas = 0 WHERE id = ?',
      [turmas[0].id]
    );

    await connection.commit();
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao encerrar turma:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível encerrar a turma.'
    });
  } finally {
    if (connection) connection.release();
  }

  for (const aluno of alunos) {
    try {
      const concluida = tipoEncerramento === 'concluida';

      await notificacaoController.criarNotificacao(
        aluno.usuario_id,
        concluida ? 'Início do pós-tratamento' : 'Turma cancelada',
        concluida
          ? `Sua turma na ${upaNome} foi concluída. Você continuará recebendo acompanhamento da equipe de saúde durante o pós-tratamento.`
          : `Sua turma na ${upaNome} foi cancelada. Entre em contato com a unidade para orientações sobre a continuidade do cuidado.`,
        concluida ? 'info' : 'alerta',
        '/my-enrollments'
      );
    } catch (error) {
      console.error('Erro ao notificar paciente:', error.code || error.name);
    }
  }

  return res.json({
    message: tipoEncerramento === 'concluida'
      ? 'Turma concluída e pós-tratamento iniciado com sucesso.'
      : 'Turma cancelada com sucesso.',
    total_alunos: alunos.length,
    turma_concluida_id: turmaConcluidaId
  });
};

exports.getTurmasConcluidas = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  try {
    const [turmas] = await pool.execute(
      `SELECT tc.*
       FROM turmas_concluidas tc
       INNER JOIN enfermeiros e ON e.upa_id = tc.upa_id
       WHERE e.id = ?
       ORDER BY tc.data_fim DESC, tc.id DESC`,
      [req.userId]
    );

    return res.json({ turmas });
  } catch (error) {
    console.error('Erro ao buscar turmas:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível buscar o histórico de turmas.'
    });
  }
};

exports.getDetalhesTurmaConcluida = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const id = Number(req.params.id);

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({ error: 'Turma inválida.' });
  }

  try {
    const [turmas] = await pool.execute(
      `SELECT tc.*
       FROM turmas_concluidas tc
       INNER JOIN enfermeiros e ON e.upa_id = tc.upa_id
       WHERE tc.id = ? AND e.id = ?`,
      [id, req.userId]
    );

    if (!turmas.length) {
      return res.status(404).json({
        error: 'Turma não encontrada nesta UPA.'
      });
    }

    const [alunos] = await pool.execute(
      `SELECT ac.*, a.status AS status_acompanhamento,
              a.id AS acompanhamento_id
       FROM alunos_concluidos ac
       LEFT JOIN acompanhamentos a
         ON a.matricula_id = ac.matricula_id
         AND a.turma_concluida_id = ac.turma_concluida_id
       WHERE ac.turma_concluida_id = ?
       ORDER BY ac.nome_completo ASC`,
      [id]
    );

    const [registros] = await pool.execute(
      `SELECT ac.id AS aluno_id,
              DATE_FORMAT(p.data, '%d/%m/%Y') AS data,
              p.status, p.observacoes
       FROM alunos_concluidos ac
       INNER JOIN matriculas m
         ON m.id = ac.matricula_id
         AND m.turma_concluida_id = ac.turma_concluida_id
       INNER JOIN presencas p ON p.matricula_id = m.id
       WHERE ac.turma_concluida_id = ?
       ORDER BY p.data ASC`,
      [id]
    );

    const datas = [...new Set(registros.map(r => r.data))];
    const registrosPorAluno = new Map();

    for (const registro of registros) {
      if (!registrosPorAluno.has(registro.aluno_id)) {
        registrosPorAluno.set(registro.aluno_id, new Map());
      }

      registrosPorAluno.get(registro.aluno_id).set(
        registro.data,
        registro
      );
    }

    const alunosComPresencas = alunos.map(aluno => {
      const presencas = {};
      const observacoes = {};
      const registrosAluno = registrosPorAluno.get(aluno.id);

      for (const data of datas) {
        const registro = registrosAluno?.get(data);

        presencas[data] = registro?.status ?? null;
        observacoes[data] = registro?.observacoes ?? null;
      }

      return {
        id: aluno.id,
        usuario_id: aluno.usuario_id,
        matricula_id: aluno.matricula_id,
        acompanhamento_id: aluno.acompanhamento_id,
        status_acompanhamento: aluno.status_acompanhamento,
        nome_completo: aluno.nome_completo,
        email: aluno.email,
        telefone: aluno.telefone,
        percentual_presenca: aluno.percentual_presenca,
        total_presencas: aluno.total_presencas,
        total_faltas: aluno.total_faltas,
        historico_preservado: aluno.matricula_id !== null,
        presencas,
        observacoes
      };
    });

    return res.json({
      turma: turmas[0],
      alunos: alunosComPresencas,
      datas
    });
  } catch (error) {
    console.error('Erro ao buscar detalhes:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível consultar os detalhes da turma.'
    });
  }
};

async function getEvolucaoAluno(matriculaId, connection = pool) {
  const [observacoes] = await connection.execute(
    `SELECT data, observacoes as observacao_semanal
     FROM presencas
     WHERE matricula_id = ? AND observacoes IS NOT NULL
     ORDER BY data ASC`,
    [matriculaId]
  );

  const evolucao = [];
  let fumandoCount = 0;
  let semFumarCount = 0;

  for (let obs of observacoes) {
    if (obs.observacao_semanal === '1- Está fumando') {
      fumandoCount++;
    } else if (obs.observacao_semanal === '2- Sem fumar') {
      semFumarCount++;
    }
    evolucao.push({
      data: obs.data,
      status: obs.observacao_semanal
    });
  }

  return {
    historico: evolucao,
    total_semanas: observacoes.length,
    semanas_fumando: fumandoCount,
    semanas_sem_fumar: semFumarCount
  };
}


exports.getPresencasDaUPA = async (req, res) => {
  try {
    const enfermeiraId = req.userId;
    const { data } = req.query;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ presencas: [] });
    }

    const upaId = enfermeira[0].upa_id;

    const query = `
      SELECT p.*, m.id as matricula_id, u.nome_completo, u.email, m.turma_horario
      FROM presencas p
      JOIN matriculas m ON p.matricula_id = m.id
      JOIN usuarios u ON m.usuario_id = u.id
      WHERE m.upa_id = ? ${data ? 'AND p.data = ?' : ''}
      ORDER BY p.data DESC, u.nome_completo ASC
    `;

    const params = data ? [upaId, data] : [upaId];
    const [presencas] = await pool.execute(query, params);

    res.json({ presencas });
  } catch (error) {
    console.error('Erro ao buscar presenças da UPA:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getEstatisticasPresenca = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const matriculaId = Number(req.params.matriculaId);

  if (!Number.isSafeInteger(matriculaId) || matriculaId <= 0) {
    return res.status(400).json({ error: 'Matrícula inválida.' });
  }

  try {
    const [registros] = await pool.execute(
      `SELECT m.id,
              COUNT(p.id) AS total,
              COUNT(CASE WHEN p.status = 'presente' THEN 1 END) AS presentes,
              COUNT(CASE WHEN p.status = 'falta' THEN 1 END) AS faltas,
              COUNT(CASE WHEN p.status = 'justificada' THEN 1 END) AS justificadas
       FROM matriculas m
       INNER JOIN enfermeiros e ON e.upa_id = m.upa_id
       LEFT JOIN presencas p ON p.matricula_id = m.id
       WHERE m.id = ? AND e.id = ?
       GROUP BY m.id`,
      [matriculaId, req.userId]
    );

    if (!registros.length) {
      return res.status(404).json({
        error: 'Matrícula não encontrada nesta unidade.'
      });
    }

    return res.json({
      total: Number(registros[0].total),
      presentes: Number(registros[0].presentes),
      faltas: Number(registros[0].faltas),
      justificadas: Number(registros[0].justificadas)
    });
  } catch (error) {
    console.error('Erro ao consultar frequência:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível consultar a frequência.'
    });
  }
};

exports.changePassword = async (req, res) => {
  try {
    const userId = req.userId;
    const { currentPassword, newPassword } = req.body || {};

    if (
      typeof currentPassword !== 'string' ||
      !currentPassword.length ||
      Buffer.byteLength(currentPassword, 'utf8') > 72 ||
      typeof newPassword !== 'string' ||
      newPassword.length < 6 ||
      Buffer.byteLength(newPassword, 'utf8') > 72 ||
      !/[A-Z]/.test(newPassword) ||
      !/[a-z]/.test(newPassword) ||
      !/[0-9]/.test(newPassword) ||
      !/[^A-Za-z0-9\s]/.test(newPassword)
    ) {
      return res.status(400).json({
        error: 'Informe uma senha válida com maiúscula, minúscula, número e caractere especial.'
      });
    }

    const bcrypt = require('bcryptjs');
    const pool = require('../config/database');

    const [users] = await pool.query('SELECT * FROM enfermeiros WHERE id = ?', [userId]);
    if (users.length === 0) {
      return res.status(404).json({ error: 'Enfermeira não encontrada' });
    }

    const user = users[0];

    // Verificar senha atual
    const isValid = await bcrypt.compare(currentPassword, user.senha);
    if (!isValid) {
      return res.status(401).json({ error: 'Senha atual incorreta' });
    }

    // Hash da nova senha
    const hashedPassword = await bcrypt.hash(newPassword, 10);

    // Atualizar senha
    await pool.query('UPDATE enfermeiros SET senha = ? WHERE id = ?', [hashedPassword, userId]);

    res.json({ message: 'Senha alterada com sucesso' });
  } catch (error) {
    console.error('Erro ao alterar senha:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getContadoresUsuarios = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }

    const [registros] = await pool.execute(
      `SELECT
              COUNT(CASE WHEN m.status IN ('em_espera', 'matriculado')
                         AND m.data_encerramento IS NULL THEN 1 END) AS total,
              COUNT(CASE WHEN m.status = 'em_espera'
                         AND m.data_encerramento IS NULL THEN 1 END) AS em_espera,
              COUNT(CASE WHEN m.status = 'matriculado'
                         AND m.data_encerramento IS NULL THEN 1 END) AS matriculado,
              COUNT(CASE WHEN m.status = 'cancelada'
                         AND m.data_encerramento > DATE_SUB(NOW(), INTERVAL 14 DAY)
                         THEN 1 END) AS cancelada
       FROM matriculas m
       INNER JOIN enfermeiros e ON e.upa_id = m.upa_id
       WHERE e.id = ?
         AND e.tipo_usuario = 'enfermeira'`,
      [req.userId]
    );

    res.set('Cache-Control', 'no-store, private');

    return res.json({
      total: Number(registros[0].total),
      em_espera: Number(registros[0].em_espera),
      matriculado: Number(registros[0].matriculado),
      cancelada: Number(registros[0].cancelada)
    });
  } catch (error) {
    console.error('Erro ao consultar contadores:', error.code || error.name);
    return res.status(500).json({
      error: 'Não foi possível consultar os contadores.'
    });
  }
};

exports.getUsuariosMatriculadosComPresencas = async (req, res) => {
  try {
    const enfermeiraId = req.userId;
    const { data } = req.query;
    const dataAtual = data || new Date().toISOString().split('T')[0];

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ usuarios: [], dataAtual });
    }

    const upaId = enfermeira[0].upa_id;

    const [usuarios] = await pool.execute(
      `SELECT u.id, u.nome_completo, u.email, u.cpf,
              m.id AS matricula_id, m.turma_horario,
              m.status AS status_matricula,
              m.cancelado_por_id,
              m.cancelado_por_tipo,
              m.cancelado_por_nome,
              m.data_encerramento,
              COALESCE(m.motivo_cancelamento, a.motivo_encerramento) AS motivo_encerramento
       FROM usuarios u
       INNER JOIN matriculas m ON u.id = m.usuario_id
       LEFT JOIN acompanhamentos a
         ON a.matricula_id = m.id
        AND a.usuario_id = u.id
        AND a.upa_id = m.upa_id
       WHERE m.upa_id = ?
         AND (
           m.status = 'matriculado'
           OR (
             m.status = 'cancelada'
             AND a.motivo_encerramento = 'Matrícula cancelada pelo próprio paciente.'
           )
         )
       ORDER BY m.turma_horario ASC, u.nome_completo ASC`,
      [upaId]
    );

    const turmasMap = {};

    const usuariosPorTurma = new Map();

    for (const usuario of usuarios) {
      const chave = JSON.stringify([
        usuario.id,
        usuario.turma_horario
      ]);

      const anterior = usuariosPorTurma.get(chave);

      const ativo = usuario.status_matricula === 'matriculado';
      const anteriorAtivo = anterior?.status_matricula === 'matriculado';

      if (
        !anterior ||
        (ativo && !anteriorAtivo) ||
        (ativo === anteriorAtivo &&
          Number(usuario.matricula_id) > Number(anterior.matricula_id))
      ) {
        usuariosPorTurma.set(chave, usuario);
      }
    }

    for (let usuario of usuariosPorTurma.values()) {
      const turma = usuario.turma_horario;
      if (!turmasMap[turma]) {
        turmasMap[turma] = {
          usuarios: [],
          turma_id: null,
          dia_semana: '',
          horario: ''
        };

        const [turmaInfo] = await pool.execute(
          'SELECT id, vagas_totais, dia_semana, horario FROM turmas WHERE upa_id = ? AND CONCAT(dia_semana, " - ", horario) = ?',
          [upaId, turma]
        );
        if (turmaInfo.length > 0) {
          turmasMap[turma].turma_id = turmaInfo[0].id;
          turmasMap[turma].vagas_totais = turmaInfo[0].vagas_totais;
          turmasMap[turma].dia_semana = turmaInfo[0].dia_semana;
          turmasMap[turma].horario = turmaInfo[0].horario;
        }
      }

      const [presenca] = await pool.execute(
        'SELECT status, observacoes FROM presencas WHERE matricula_id = ? AND data = ?',
        [usuario.matricula_id, dataAtual]
      );

      usuario.presenca_status = presenca.length > 0 ? presenca[0].status : null;
      usuario.presenca_observacoes = presenca.length > 0 ? presenca[0].observacoes : null;
      usuario.observacao_semanal = presenca.length > 0 ? presenca[0].observacoes : null;

      turmasMap[turma].usuarios.push(usuario);
    }

    const turmas = [];
    const hoje = new Date();
    hoje.setHours(0, 0, 0, 0);

    for (const [nome, dataTurma] of Object.entries(turmasMap)) {
      let proximaAula = null;

      if (dataTurma.turma_id) {
        const [cronogramaRows] = await pool.execute(
          `SELECT c.*,
                  DATE_FORMAT(c.data, '%d/%m/%Y') as data_formatada
           FROM cronograma c
           WHERE c.turma_id = ? AND c.turma_concluida_id IS NULL
           ORDER BY c.data ASC`,
          [dataTurma.turma_id]
        );

        for (const aula of cronogramaRows) {
          const dataAula = new Date(aula.data);
          if (dataAula >= hoje) {
            proximaAula = {
              data_formatada: aula.data_formatada,
              horario: aula.horario,
              numero: aula.numero_aula
            };
            break;
          }
        }
      }

turmas.push({
  nome: dataTurma.dia_semana + ' - ' + dataTurma.horario,
  dia_semana: dataTurma.dia_semana,
  horario: dataTurma.horario,
  usuarios: dataTurma.usuarios,
  vagas_totais: dataTurma.vagas_totais || 4,
  proxima_aula: proximaAula
});
console.log('DEBUG - dia_semana:', dataTurma.dia_semana);
console.log('DEBUG - horario:', dataTurma.horario);
console.log('DEBUG - nome completo:', dataTurma.dia_semana + ' - ' + dataTurma.horario);
    }

    res.json({ turmas, dataAtual });
  } catch (error) {
    console.error('Erro ao buscar usuários matriculados:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.salvarPresencasEmLote = async (req, res) => {
  const { presencas, data } = req.body;

  return salvarPresencasProtegidas(
    req,
    res,
    data,
    presencas,
    'Presenças salvas com sucesso.'
  );
};

async function salvarPresencasProtegidas(req, res, data, presencas, mensagem) {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const dataValida = typeof data === 'string' &&
    /^\d{4}-\d{2}-\d{2}$/.test(data) &&
    !Number.isNaN(Date.parse(data)) &&
    new Date(data).toISOString().slice(0, 10) === data;

  if (!dataValida || !Array.isArray(presencas) ||
      !presencas.length || presencas.length > 500) {
    return res.status(400).json({ error: 'Dados de presença inválidos.' });
  }

  const registros = [];
  const ids = new Set();

  for (const item of presencas) {
    if (!item || typeof item !== 'object') {
      return res.status(400).json({ error: 'Registro inválido.' });
    }

    const matriculaId = Number(item.matriculaId);
    const observacao = item.observacao || null;

    if (!Number.isSafeInteger(matriculaId) ||
        matriculaId <= 0 ||
        ids.has(matriculaId) ||
        !['presente', 'falta', 'justificada'].includes(item.status) ||
        ![null, '1- Está fumando', '2- Sem fumar'].includes(observacao)) {
      return res.status(400).json({
        error: 'Registro de presença inválido ou duplicado.'
      });
    }

    ids.add(matriculaId);

    registros.push({
      matriculaId,
      status: item.status,
      observacao
    });
  }

  registros.sort((a, b) => a.matriculaId - b.matriculaId);

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [enfermeiras] = await connection.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ? FOR UPDATE',
      [req.userId]
    );

    if (!enfermeiras.length || !enfermeiras[0].upa_id) {
      await connection.rollback();

      return res.status(403).json({
        error: 'Profissional sem unidade vinculada.'
      });
    }

    const upaId = enfermeiras[0].upa_id;

    for (const registro of registros) {
      const [matriculas] = await connection.execute(
        `SELECT id, status, data_encerramento
         FROM matriculas
         WHERE id = ? AND upa_id = ?
         FOR UPDATE`,
        [registro.matriculaId, upaId]
      );

      if (!matriculas.length) {
        await connection.rollback();

        return res.status(404).json({
          error: 'Matrícula não encontrada nesta unidade.'
        });
      }

      if (matriculas[0].status !== 'matriculado' ||
          matriculas[0].data_encerramento) {
        await connection.rollback();

        return res.status(409).json({
          error: 'Não é permitido alterar presenças de matrículas inativas.'
        });
      }

      await connection.execute(
        `INSERT INTO presencas
         (matricula_id, data, status, observacoes)
         VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           status = VALUES(status),
           observacoes = VALUES(observacoes)`,
        [
          registro.matriculaId,
          data,
          registro.status,
          registro.observacao
        ]
      );
    }

    await connection.commit();

    return res.json({ message: mensagem });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao salvar presenças:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível salvar as presenças.'
    });
  } finally {
    if (connection) connection.release();
  }
}

exports.getHistoricoDetalhado = async (req, res) => {
  try {
    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ turmas: [] });
    }

    const upaId = enfermeira[0].upa_id;

    const [turmas] = await pool.execute(
      `SELECT DISTINCT m.turma_horario
       FROM matriculas m
       WHERE m.upa_id = ? AND m.status = 'matriculado'
       ORDER BY m.turma_horario ASC`,
      [upaId]
    );

    const resultado = [];

    for (let turma of turmas) {
      const [usuarios] = await pool.execute(
        `SELECT u.id, u.nome_completo, m.id as matricula_id
         FROM usuarios u
         INNER JOIN matriculas m ON u.id = m.usuario_id
         WHERE m.upa_id = ? AND m.turma_horario = ? AND m.status = 'matriculado'
         ORDER BY u.nome_completo ASC`,
        [upaId, turma.turma_horario]
      );

      const [datas] = await pool.execute(
        `SELECT DISTINCT p.data,
                DATE_FORMAT(p.data, '%d/%m/%Y') as data_formatada
         FROM presencas p
         JOIN matriculas m ON p.matricula_id = m.id
         WHERE m.upa_id = ? AND m.turma_horario = ? AND m.status = 'matriculado' AND m.data_encerramento IS NULL
         ORDER BY p.data ASC`,
        [upaId, turma.turma_horario]
      );

      const usuariosComPresencas = [];

      for (let usuario of usuarios) {
        const presencasPorData = {};
        const observacoesPorData = {};

        for (let data of datas) {
          const [presenca] = await pool.execute(
            'SELECT status, observacoes FROM presencas WHERE matricula_id = ? AND data = ?',
            [usuario.matricula_id, data.data]
          );
          presencasPorData[data.data_formatada] = presenca.length > 0 ? presenca[0].status : null;
          observacoesPorData[data.data_formatada] = presenca.length > 0 ? presenca[0].observacoes : null;
        }

        usuariosComPresencas.push({
          id: usuario.id,
          nome: usuario.nome_completo,
          presencas: presencasPorData,
          observacoes: observacoesPorData
        });
      }

      resultado.push({
        turma: turma.turma_horario,
        datas: datas.map(d => d.data_formatada),
        usuarios: usuariosComPresencas
      });
    }

    res.json({ turmas: resultado });
  } catch (error) {
    console.error('Erro ao buscar histórico detalhado:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getHistoricoPorUsuario = async (req, res) => {
  try {
    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ turmas: [] });
    }

    const upaId = enfermeira[0].upa_id;

    const [usuarios] = await pool.execute(
      `SELECT u.id, u.nome_completo, u.email, m.id as matricula_id, m.turma_horario
       FROM usuarios u
       INNER JOIN matriculas m ON u.id = m.usuario_id
       WHERE m.upa_id = ? AND m.status = 'matriculado'
       ORDER BY m.turma_horario ASC, u.nome_completo ASC`,
      [upaId]
    );

    const turmasMap = {};

    for (let usuario of usuarios) {
      const turma = usuario.turma_horario;
      if (!turmasMap[turma]) {
        turmasMap[turma] = [];
      }

      const [stats] = await pool.execute(
        `SELECT
          COUNT(CASE WHEN status = 'presente' THEN 1 END) as presentes,
          COUNT(CASE WHEN status = 'falta' THEN 1 END) as faltas,
          COUNT(*) as total
         FROM presencas
         WHERE matricula_id = ?`,
        [usuario.matricula_id]
      );

      usuario.presentes = stats[0].presentes || 0;
      usuario.faltas = stats[0].faltas || 0;
      usuario.total_presencas = stats[0].total || 0;

      const percentual = usuario.total_presencas > 0
        ? (usuario.presentes / usuario.total_presencas) * 100
        : 0;
      usuario.percentual_presenca = percentual.toFixed(1);

      turmasMap[turma].push(usuario);
    }

    const turmas = Object.keys(turmasMap).map(turma => ({
      nome: turma,
      usuarios: turmasMap[turma]
    }));

    res.json({ turmas });
  } catch (error) {
    console.error('Erro ao buscar histórico por usuário:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getHistoricoPresencas = async (req, res) => {
  try {
    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ historico: [] });
    }

    const upaId = enfermeira[0].upa_id;

    const [historico] = await pool.execute(
      `SELECT p.data,
              COUNT(CASE WHEN p.status = 'presente' THEN 1 END) as presentes,
              COUNT(CASE WHEN p.status = 'falta' THEN 1 END) as faltas,
              COUNT(p.id) as total
       FROM presencas p
       JOIN matriculas m ON p.matricula_id = m.id
       WHERE m.upa_id = ?
       GROUP BY p.data
       ORDER BY p.data DESC
       LIMIT 30`,
      [upaId]
    );

    res.json({ historico });
  } catch (error) {
    console.error('Erro ao buscar histórico:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};


exports.getPacientesUnificados = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }
    const [profissionais] = await pool.execute(
      "SELECT upa_id FROM enfermeiros WHERE id = ? AND tipo_usuario = 'enfermeira' AND upa_id IS NOT NULL",
      [req.userId]
    );
    if (!profissionais.length) return res.status(403).json({ error: 'Profissional sem unidade vinculada.' });
    const upa = profissionais[0].upa_id;
    const page = Math.max(1, Math.min(100000, parseInt(req.query.page) || 1));
    const search = String(req.query.search || '').trim().slice(0, 150);
    const status = String(req.query.status || '');
    const turma = String(req.query.turma || '').slice(0, 255);
    const matriculaStatuses = ['em_espera', 'matriculado', 'cancelada'];
    const acompanhamentoStatuses = ['em_tratamento', 'pos_tratamento', 'encerrado', 'interrompido'];
    if (status && ![...matriculaStatuses, ...acompanhamentoStatuses, 'ativos', 'historico', 'acompanhamento'].includes(status)) {
      return res.status(400).json({ error: 'Filtro inválido.' });
    }
    const base = `FROM usuarios u
      LEFT JOIN matriculas m ON m.id = (
        SELECT x.id FROM matriculas x WHERE x.usuario_id = u.id AND x.upa_id = ?
          AND ((x.status IN ('em_espera','matriculado') AND x.data_encerramento IS NULL)
            OR (x.status = 'cancelada' AND x.data_encerramento > DATE_SUB(NOW(), INTERVAL 14 DAY)))
        ORDER BY CASE WHEN x.status = 'matriculado' THEN 0 WHEN x.status = 'em_espera' THEN 1 ELSE 2 END, x.id DESC LIMIT 1)
      LEFT JOIN acompanhamentos a ON a.id = (
        SELECT x.id FROM acompanhamentos x WHERE x.usuario_id = u.id AND x.upa_id = ?
        ORDER BY CASE WHEN x.status IN ('em_tratamento','pos_tratamento') AND x.data_encerramento IS NULL THEN 0 ELSE 1 END, x.id DESC LIMIT 1)
      LEFT JOIN matriculas am ON am.id = a.matricula_id AND am.upa_id = a.upa_id AND am.usuario_id = u.id
      LEFT JOIN turmas_concluidas tc ON tc.id = a.turma_concluida_id AND tc.upa_id = a.upa_id
      WHERE (m.id IS NOT NULL OR a.id IS NOT NULL)`;
    const params = [upa, upa];
    const ativo = "(COALESCE(m.status IN ('em_espera','matriculado'),0) OR COALESCE(a.status IN ('em_tratamento','pos_tratamento') AND a.data_encerramento IS NULL,0))";
    const [counts] = await pool.execute(`SELECT COUNT(*) AS total,
      COALESCE(SUM(m.status = 'em_espera'),0) AS em_espera,
      COALESCE(SUM(m.status = 'matriculado'),0) AS matriculado,
      COALESCE(SUM(a.status IN ('em_tratamento','pos_tratamento') AND a.data_encerramento IS NULL),0) AS acompanhamento,
      COALESCE(SUM(NOT ${ativo}),0) AS historico ${base}`, params);
    const [turmas] = await pool.execute(`SELECT DISTINCT COALESCE(m.turma_horario,tc.turma_horario,am.turma_horario) AS nome ${base} ORDER BY nome`, params);
    let filtros = '';
    const args = [...params];
    if (matriculaStatuses.includes(status)) { filtros += ' AND m.status = ?'; args.push(status); }
    if (acompanhamentoStatuses.includes(status)) { filtros += ' AND a.status = ?'; args.push(status); }
    if (status === 'ativos') filtros += ` AND ${ativo}`;
    if (status === 'acompanhamento') filtros += " AND a.status IN ('em_tratamento','pos_tratamento') AND a.data_encerramento IS NULL";
    if (status === 'historico') filtros += ` AND NOT ${ativo}`;
    if (turma) { filtros += ' AND COALESCE(m.turma_horario,tc.turma_horario,am.turma_horario) = ?'; args.push(turma); }
    if (search) {
      filtros += ' AND (u.nome_completo LIKE ? OR u.email LIKE ? OR u.cpf LIKE ?';
      args.push(...Array(3).fill(`%${search}%`));
      if (/^\d+$/.test(search) && Number.isSafeInteger(Number(search))) {
        filtros += ' OR EXISTS (SELECT 1 FROM matriculas sm WHERE sm.usuario_id = u.id AND sm.upa_id = ? AND sm.id = ?)';
        args.push(upa, Number(search));
      }
      filtros += ')';
    }
    const [totalRows] = await pool.execute(`SELECT COUNT(*) AS total ${base} ${filtros}`, args);
    const total = Number(totalRows[0].total);
    const [usuarios] = await pool.query(`SELECT u.id,u.nome_completo,u.email,
      m.id AS matricula_id,m.status AS status_matricula,m.turma_horario AS turma_matricula,
      a.id AS acompanhamento_id,a.status AS status_acompanhamento,a.data_encerramento AS fim_acompanhamento,
      a.matricula_id AS matricula_acompanhamento_id,COALESCE(tc.turma_horario,am.turma_horario) AS turma_acompanhamento,
      COALESCE(m.turma_horario,tc.turma_horario,am.turma_horario) AS turma_horario
      ${base} ${filtros} ORDER BY CASE WHEN m.status = 'em_espera' THEN 0 WHEN ${ativo} THEN 1 ELSE 2 END,u.nome_completo,u.id LIMIT ? OFFSET ?`, [...args,10,(page-1)*10]);
    res.set('Cache-Control','no-store, private');
    return res.json({ usuarios,total,totalPages:Math.ceil(total/10),contadores:counts[0],turmas:turmas.map(t=>t.nome).filter(Boolean) });
  } catch (error) {
    console.error('Erro ao consultar pacientes:', error.code || error.name);
    return res.status(500).json({ error: 'Não foi possível consultar os pacientes.' });
  }
};

exports.getUsuariosDaUPA = async (req, res) => {
  try {
    if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
      return res.status(403).json({ error: 'Acesso não autorizado.' });
    }

    const page = Math.max(1, Math.min(100000, parseInt(req.query.page) || 1));
    const limit = Math.max(1, Math.min(100, parseInt(req.query.limit) || 10));
    const search = String(req.query.search || '').trim().slice(0, 150);
    const status = String(req.query.status || '');
    const offset = (page - 1) * limit;

    res.set('Cache-Control', 'no-store, private');

    if (status && !['em_espera', 'matriculado', 'cancelada'].includes(status)) {
      return res.json({ usuarios: [], total: 0, page, totalPages: 0 });
    }

    const [enfermeiras] = await pool.execute(
      `SELECT upa_id FROM enfermeiros
       WHERE id = ? AND tipo_usuario = 'enfermeira'`,
      [req.userId]
    );

    if (!enfermeiras.length || !enfermeiras[0].upa_id) {
      return res.json({ usuarios: [], total: 0, page, totalPages: 0 });
    }

    let base = `
      FROM usuarios u
      INNER JOIN matriculas m ON u.id = m.usuario_id
      WHERE m.upa_id = ?
    `;

    const params = [enfermeiras[0].upa_id];

    if (status === 'cancelada') {
      base += " AND m.status = 'cancelada' AND m.data_encerramento > DATE_SUB(NOW(), INTERVAL 14 DAY)";
    } else {
      base += " AND m.status IN ('em_espera', 'matriculado') AND m.data_encerramento IS NULL";

      if (status) {
        base += ' AND m.status = ?';
        params.push(status);
      }
    }

    if (search) {
      const numeroMatricula = /^\d+$/.test(search)
        ? Number(search)
        : null;

      const matriculaValida =
        Number.isSafeInteger(numeroMatricula) &&
        numeroMatricula > 0;

      if (matriculaValida) {
        base += ' AND (u.nome_completo LIKE ? OR u.email LIKE ? OR u.cpf LIKE ? OR m.id = ?)';
        params.push(
          `%${search}%`,
          `%${search}%`,
          `%${search}%`,
          numeroMatricula
        );
      } else {
        base += ' AND (u.nome_completo LIKE ? OR u.email LIKE ? OR u.cpf LIKE ?)';
        params.push(`%${search}%`, `%${search}%`, `%${search}%`);
      }
    }

    const [usuarios] = await pool.query(
      `SELECT u.id, u.nome_completo, u.email, u.telefone,
              u.cpf, u.idade, u.created_at,
              m.id AS matricula_id, m.turma_horario,
              m.segunda_opcao_turma, m.status, m.escolaridade,
              m.score_fagestrom, m.medicamento, m.comorbidades,
              DATE_FORMAT(m.data_encerramento, '%d/%m/%Y') AS data_encerramento,
              m.cancelado_por_id,
              m.cancelado_por_tipo,
              m.cancelado_por_nome,
              m.motivo_cancelamento,
              COALESCE(m.motivo_cancelamento, (SELECT a.motivo_encerramento
               FROM acompanhamentos a
               WHERE a.matricula_id = m.id
                 AND a.usuario_id = u.id
                 AND a.upa_id = m.upa_id
               ORDER BY a.id DESC
               LIMIT 1)) AS motivo_encerramento
       ${base}
       ORDER BY CASE WHEN m.status = 'em_espera' THEN 0 ELSE 1 END,
                m.created_at DESC, m.id DESC
       LIMIT ? OFFSET ?`,
      [...params, limit, offset]
    );

    const [contagem] = await pool.execute(
      `SELECT COUNT(*) AS total ${base}`,
      params
    );

    const total = Number(contagem[0].total);

    return res.json({
      usuarios,
      total,
      page,
      totalPages: Math.ceil(total / limit)
    });
  } catch (error) {
    console.error('Erro ao consultar matrículas:', error.code || error.name);
    return res.status(500).json({
      error: 'Não foi possível consultar as matrículas.'
    });
  }
};

exports.getTurmasComCronograma = async (req, res) => {
  try {
    const enfermeiraId = req.userId;

    const [enfermeira] = await pool.execute(
      'SELECT upa_id FROM enfermeiros WHERE id = ?',
      [enfermeiraId]
    );

    if (enfermeira.length === 0 || !enfermeira[0].upa_id) {
      return res.json({ turmas: [] });
    }

    const upaId = enfermeira[0].upa_id;

    const [turmas] = await pool.execute(
      `SELECT t.id, t.dia_semana, t.horario, t.vagas_totais, t.vagas_ocupadas,
              CONCAT(t.dia_semana, ' - ', t.horario) as nome
       FROM turmas t
       WHERE t.upa_id = ?
       ORDER BY FIELD(t.dia_semana, 'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sábado'),
                t.horario`,
      [upaId]
    );

    for (let turma of turmas) {
      const [aulas] = await pool.execute(
        `SELECT c.*, DATE_FORMAT(c.data, '%d/%m/%Y') as data_formatada
         FROM cronograma c
         WHERE c.turma_id = ? AND c.turma_concluida_id IS NULL
         ORDER BY c.numero_aula ASC`,
        [turma.id]
      );
      turma.aulas = aulas;
    }

    res.json({ turmas });
  } catch (error) {
    console.error('Erro ao buscar turmas com cronograma:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getCronograma = async (req, res) => {
  try {
    const { matriculaId } = req.params;

    const [matricula] = await pool.execute(
      `SELECT m.*, u.nome_completo
       FROM matriculas m
       JOIN usuarios u ON m.usuario_id = u.id
       WHERE m.id = ?`,
      [matriculaId]
    );

    if (matricula.length === 0) {
      return res.status(404).json({ error: 'Matrícula não encontrada' });
    }

    const [turma] = await pool.execute(
      `SELECT t.id, t.dia_semana, t.horario as turma_horario
       FROM turmas t
       WHERE t.upa_id = ? AND CONCAT(t.dia_semana, ' - ', t.horario) = ?`,
      [matricula[0].upa_id, matricula[0].turma_horario]
    );

    if (turma.length === 0) {
      return res.json({
        aulas: [],
        total_aulas: 0,
        data_inicio: '',
        turma: matricula[0].turma_horario,
        proxima_aula: null
      });
    }

    const [aulas] = await pool.execute(
      `SELECT c.*, DATE_FORMAT(c.data, '%d/%m/%Y') as data_formatada
       FROM cronograma c
       WHERE c.turma_id = ? AND c.turma_concluida_id IS NULL
       ORDER BY c.numero_aula ASC`,
      [turma[0].id]
    );

    const hoje = new Date();
    hoje.setHours(0, 0, 0, 0);

    let proximaAula = null;
    for (const aula of aulas) {
      const dataAula = new Date(aula.data);
      if (dataAula >= hoje) {
        proximaAula = {
          data_formatada: aula.data_formatada,
          horario: aula.horario,
          numero: aula.numero_aula
        };
        break;
      }
    }

    const aulasFormatadas = aulas.map(aula => ({
      numero: aula.numero_aula,
      data: aula.data,
      data_formatada: aula.data_formatada,
      horario: aula.horario,
      mes: aula.mes
    }));

    const dataInicio = aulas.length > 0 ? aulas[0].data_formatada : '';

    res.json({
      aulas: aulasFormatadas,
      total_aulas: aulas.length,
      data_inicio: dataInicio,
      turma: matricula[0].turma_horario,
      proxima_aula: proximaAula
    });

  } catch (error) {
    console.error('Erro ao buscar cronograma:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getUserData = async (req, res) => {
  try {
    const userId = req.userId;

    const [rows] = await pool.execute(
      'SELECT id, nome_completo, email, telefone, cpf, upa_id, tipo_usuario, created_at FROM enfermeiros WHERE id = ?',
      [userId]
    );

    const user = rows[0];

    if (!user) {
      return res.status(404).json({ message: 'Enfermeira não encontrada' });
    }

    res.json({
      success: true,
      user: {
        id: user.id,
        nomeCompleto: user.nome_completo || '',
        sexo: '',
        dataNascimento: null,
        idade: null,
        email: user.email || '',
        cpf: user.cpf || '',
        telefone: user.telefone || '',
        scoreFagestrom: null,
        stop_date: null,
        target_days: null,
        cigarros_por_dia: null,
        valor_carteira: null,
        is_admin: 0,
        tipo_usuario: user.tipo_usuario || 'enfermeira',
        upa_id: user.upa_id || null,
      }
    });
  } catch (error) {
    console.error('Erro em getUserData enfermeira:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar dados da enfermeira: ' });
  }
};

exports.adicionarAulaCronograma = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const { turmaId, numeroAula, data, horario, mes } = req.body;
  const id = Number(turmaId);
  const numero = Number(numeroAula);

  const dataValida = typeof data === 'string' &&
    /^\d{4}-\d{2}-\d{2}$/.test(data) &&
    !Number.isNaN(Date.parse(data)) &&
    new Date(data).toISOString().slice(0, 10) === data;

  if (!Number.isSafeInteger(id) || id <= 0 ||
      !Number.isSafeInteger(numero) || numero <= 0 ||
      !dataValida ||
      typeof horario !== 'string' || !horario.trim() ||
      mes === undefined || mes === null || mes === '') {
    return res.status(400).json({ error: 'Dados da aula inválidos.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [turmas] = await connection.execute(
      `SELECT t.id, t.dia_semana
       FROM turmas t
       INNER JOIN enfermeiros e ON e.upa_id = t.upa_id
       WHERE t.id = ? AND e.id = ?
       FOR UPDATE`,
      [id, req.userId]
    );

    if (!turmas.length) {
      await connection.rollback();

      return res.status(403).json({
        error: 'Turma não disponível nesta unidade.'
      });
    }

    const diasSemana = {
      domingo: 0,
      segunda: 1,
      terca: 2,
      quarta: 3,
      quinta: 4,
      sexta: 5,
      sabado: 6
    };

    const diaTurma = String(turmas[0].dia_semana || '')
      .trim()
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .split(/[\s-]+/)[0];

    const diaSelecionado = new Date(`${data}T00:00:00Z`).getUTCDay();

    if (!Object.prototype.hasOwnProperty.call(diasSemana, diaTurma) ||
        diasSemana[diaTurma] !== diaSelecionado) {
      await connection.rollback();

      return res.status(400).json({
        error: 'A data deve corresponder ao dia da semana da turma.',
        code: 'DIA_TURMA_INVALIDO'
      });
    }

    const [existentes] = await connection.execute(
      `SELECT id FROM cronograma
       WHERE turma_id = ?
         AND numero_aula = ?
         AND turma_concluida_id IS NULL
       FOR UPDATE`,
      [id, numero]
    );

    if (existentes.length) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Já existe uma aula com esse número nesta turma.',
        code: 'NUMERO_AULA_DUPLICADO'
      });
    }

    const [resultado] = await connection.execute(
      `INSERT INTO cronograma
       (turma_id, numero_aula, data, horario, mes, turma_concluida_id)
       VALUES (?, ?, ?, ?, ?, NULL)`,
      [id, numero, data, horario, mes]
    );

    await connection.commit();

    return res.json({
      message: 'Aula adicionada com sucesso.',
      id: resultado.insertId
    });
  } catch (error) {
    if (connection) await connection.rollback();

    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        error: 'Já existe uma aula com esse número nesta turma.',
        code: 'NUMERO_AULA_DUPLICADO'
      });
    }

    console.error('Erro ao adicionar aula:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível adicionar a aula.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.deletarAulaCronograma = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const id = Number(req.params.id);

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({ error: 'Aula inválida.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [aulas] = await connection.execute(
      `SELECT c.id, c.turma_concluida_id, c.data,
              t.id AS turma_id, t.upa_id,
              CONCAT(t.dia_semana, ' - ', t.horario) AS turma_horario
       FROM cronograma c
       INNER JOIN turmas t ON t.id = c.turma_id
       INNER JOIN enfermeiros e ON e.upa_id = t.upa_id
       WHERE c.id = ? AND e.id = ?
       FOR UPDATE`,
      [id, req.userId]
    );

    if (!aulas.length) {
      await connection.rollback();

      return res.status(404).json({
        error: 'Aula não encontrada nesta unidade.'
      });
    }

    const aula = aulas[0];

    if (aula.turma_concluida_id !== null) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Aulas arquivadas não podem ser excluídas.'
      });
    }

    const [prontuarios] = await connection.execute(
      `SELECT id FROM prontuario_registros
       WHERE cronograma_id = ?
       LIMIT 1 FOR UPDATE`,
      [id]
    );

    const [presencas] = await connection.execute(
      `SELECT p.id
       FROM presencas p
       INNER JOIN matriculas m ON m.id = p.matricula_id
       WHERE m.upa_id = ?
         AND m.turma_horario = ?
         AND m.status = 'matriculado'
         AND p.data = ?
       LIMIT 1 FOR UPDATE`,
      [aula.upa_id, aula.turma_horario, aula.data]
    );

    if (prontuarios.length || presencas.length) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Esta aula possui registros de atendimento ou frequência.'
      });
    }

    await connection.execute(
      `DELETE FROM cronograma
       WHERE id = ? AND turma_concluida_id IS NULL`,
      [id]
    );

    await connection.commit();

    return res.json({ message: 'Aula excluída com sucesso.' });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao excluir aula:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível excluir a aula.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.deletarTodasAulasCronograma = async (req, res) => {
  if (req.userTipo !== 'enfermeira' || req.userTable !== 'enfermeiros') {
    return res.status(403).json({ error: 'Acesso n\u00e3o autorizado.' });
  }

  const turmaId = Number(req.params.turmaId);

  if (!Number.isSafeInteger(turmaId) || turmaId <= 0) {
    return res.status(400).json({ error: 'Turma inv\u00e1lida.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [turmas] = await connection.execute(
      `SELECT t.id, t.upa_id,
              CONCAT(t.dia_semana, ' - ', t.horario) AS turma_horario
       FROM turmas t
       INNER JOIN enfermeiros e ON e.upa_id = t.upa_id
       WHERE t.id = ? AND e.id = ?
       FOR UPDATE`,
      [turmaId, req.userId]
    );

    if (!turmas.length) {
      await connection.rollback();
      return res.status(404).json({
        error: 'Turma n\u00e3o encontrada nesta unidade.'
      });
    }

    const turma = turmas[0];

    const [aulas] = await connection.execute(
      `SELECT id, data FROM cronograma
       WHERE turma_id = ? AND turma_concluida_id IS NULL
       FOR UPDATE`,
      [turmaId]
    );

    if (!aulas.length) {
      await connection.commit();
      return res.json({ excluidas: 0 });
    }

    for (const aula of aulas) {
      const [prontuarios] = await connection.execute(
        `SELECT id FROM prontuario_registros
         WHERE cronograma_id = ?
         LIMIT 1 FOR UPDATE`,
        [aula.id]
      );

      const [presencas] = await connection.execute(
        `SELECT p.id
         FROM presencas p
         INNER JOIN matriculas m ON m.id = p.matricula_id
         WHERE m.upa_id = ?
           AND m.turma_horario = ?
           AND p.data = ?
         LIMIT 1 FOR UPDATE`,
        [turma.upa_id, turma.turma_horario, aula.data]
      );

      if (prontuarios.length || presencas.length) {
        await connection.rollback();

        return res.status(409).json({
          error: 'Existem aulas com registros de atendimento ou frequ\u00eancia. Nenhuma aula foi exclu\u00edda.'
        });
      }
    }

    const ids = aulas.map(aula => aula.id);
    const placeholders = ids.map(() => '?').join(', ');

    const [resultado] = await connection.execute(
      `DELETE FROM cronograma
       WHERE turma_id = ?
         AND turma_concluida_id IS NULL
         AND id IN (${placeholders})`,
      [turmaId, ...ids]
    );

    await connection.commit();

    return res.json({
      message: 'Aulas exclu\u00eddas com sucesso.',
      excluidas: resultado.affectedRows
    });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao excluir cronograma:', error.code || error.name);

    return res.status(500).json({
      error: 'N\u00e3o foi poss\u00edvel excluir as aulas.'
    });
  } finally {
    if (connection) connection.release();
  }
};

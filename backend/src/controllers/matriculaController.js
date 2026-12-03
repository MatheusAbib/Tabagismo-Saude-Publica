const pool = require('../config/database');
const notificacaoController = require('./notificacaoController');
const acompanhamentoService = require('../services/acompanhamentoService');

exports.atualizarStatusMatricula = async (req, res) => {
  const administrador = req.userTipo === 'admin' && req.userTable === 'usuarios';
  const enfermeira = req.userTipo === 'enfermeira' && req.userTable === 'enfermeiros';

  if (!administrador && !enfermeira) {
    return res.status(403).json({ error: 'Acesso não autorizado.' });
  }

  const { status, turmaEscolhida } = req.body;
  const matriculaId = Number(req.body.matriculaId);

  if (!Number.isSafeInteger(matriculaId) || matriculaId <= 0 ||
      !['em_espera', 'matriculado', 'cancelada'].includes(status)) {
    return res.status(400).json({ error: 'Dados inválidos.' });
  }

  let connection;
  let matricula;
  let turmaParaAlocar;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [matriculas] = await connection.execute(
      administrador
        ? 'SELECT m.* FROM matriculas m WHERE m.id = ? FOR UPDATE'
        : `SELECT m.*
           FROM matriculas m
           INNER JOIN enfermeiros e ON e.upa_id = m.upa_id
           WHERE m.id = ? AND e.id = ?
           FOR UPDATE`,
      administrador ? [matriculaId] : [matriculaId, req.userId]
    );

    if (!matriculas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'Matrícula não encontrada nesta UPA.' });
    }

    matricula = matriculas[0];

    if (matricula.data_encerramento || matricula.turma_concluida_id ||
        !['em_espera', 'matriculado'].includes(matricula.status)) {
      await connection.rollback();
      return res.status(409).json({
        error: 'Esta matrícula não pode mais ser alterada.'
      });
    }

    if (matricula.status === 'matriculado' && status === 'em_espera') {
      await connection.rollback();
      return res.status(409).json({
        error: 'Uma matrícula confirmada não pode retornar à lista de espera.'
      });
    }
    turmaParaAlocar = matricula.turma_horario;

    if (status === 'cancelada') {
      turmaParaAlocar = matricula.turma_horario;
    } else if (turmaEscolhida === 'segunda') {
      turmaParaAlocar = matricula.segunda_opcao_turma;
    } else if (turmaEscolhida && turmaEscolhida !== 'primeira') {
      turmaParaAlocar = turmaEscolhida;
    }

    if (!turmaParaAlocar ||
        ![matricula.turma_horario, matricula.segunda_opcao_turma].includes(turmaParaAlocar)) {
      await connection.rollback();
      return res.status(400).json({ error: 'Turma inválida.' });
    }

    const estavaMatriculado = matricula.status === 'matriculado';
    const seraMatriculado = status === 'matriculado';
    const mudouTurma = matricula.turma_horario !== turmaParaAlocar;

    if (estavaMatriculado && (!seraMatriculado || mudouTurma)) {
      await connection.execute(
        `UPDATE turmas
         SET vagas_ocupadas = GREATEST(vagas_ocupadas - 1, 0)
         WHERE upa_id = ? AND CONCAT(dia_semana, ' - ', horario) = ?`,
        [matricula.upa_id, matricula.turma_horario]
      );
    }

    if (seraMatriculado && (!estavaMatriculado || mudouTurma)) {
      const [turmas] = await connection.execute(
        `SELECT id, vagas_totais, vagas_ocupadas
         FROM turmas
         WHERE upa_id = ? AND CONCAT(dia_semana, ' - ', horario) = ?
         FOR UPDATE`,
        [matricula.upa_id, turmaParaAlocar]
      );

      if (turmas.length !== 1) {
        await connection.rollback();
        return res.status(404).json({ error: 'Turma não encontrada ou duplicada.' });
      }

      if (turmas[0].vagas_ocupadas >= turmas[0].vagas_totais) {
        await connection.rollback();
        return res.status(409).json({ error: 'Esta turma não possui vagas disponíveis.' });
      }

      await connection.execute(
        'UPDATE turmas SET vagas_ocupadas = vagas_ocupadas + 1 WHERE id = ?',
        [turmas[0].id]
      );
    }

    await connection.execute(
      'UPDATE matriculas SET status = ?, turma_horario = ? WHERE id = ?',
      [status, turmaParaAlocar, matriculaId]
    );

    if (status === 'matriculado') {
      await acompanhamentoService.iniciar(
        connection,
        matriculaId,
        !estavaMatriculado
      );
    }

    if (status === 'cancelada') {
      if (estavaMatriculado) {
        const acompanhamentoId = await acompanhamentoService.iniciarCancelamento(
          connection,
          matricula
        );

        await connection.execute(
          `UPDATE acompanhamentos
           SET status = 'interrompido',
               data_encerramento = CURDATE(),
               motivo_encerramento = ?,
               enfermeiro_encerramento_id = ?,
               updated_at = NOW()
           WHERE id = ? AND status = 'em_tratamento'`,
          [
            'Matrícula cancelada pela equipe responsável.',
            enfermeira ? req.userId : null,
            acompanhamentoId
          ]
        );
      }

      const [responsaveis] = await connection.execute(
        enfermeira
          ? 'SELECT nome_completo FROM enfermeiros WHERE id = ?'
          : 'SELECT nome_completo FROM usuarios WHERE id = ?',
        [req.userId]
      );

      if (!responsaveis.length) {
        throw new Error('Responsavel pelo cancelamento nao encontrado.');
      }

      await connection.execute(
        `UPDATE matriculas
         SET data_encerramento = NOW(),
             cancelado_por_id = ?,
             cancelado_por_tipo = ?,
             cancelado_por_nome = ?,
             motivo_cancelamento = ?
         WHERE id = ?`,
        [
          req.userId,
          enfermeira ? 'enfermeiro' : 'admin',
          responsaveis[0].nome_completo,
          'Matr\u00edcula cancelada pela equipe respons\u00e1vel.',
          matriculaId
        ]
      );
    }

    await connection.commit();
  } catch (error) {
    if (connection) await connection.rollback();
    console.error('Erro ao atualizar matrícula:', error.code);
    return res.status(500).json({ error: 'Erro ao atualizar matrícula.' });
  } finally {
    if (connection) connection.release();
  }

  if (status === 'matriculado' &&
      (matricula.status !== 'matriculado' || matricula.turma_horario !== turmaParaAlocar)) {
    try {
      await notificacaoController.criarNotificacao(
        matricula.usuario_id,
        'Matrícula Confirmada',
        'Sua matrícula foi confirmada.\n\nUPA: ' + matricula.upa_nome +
        '\n\nTurma: ' + turmaParaAlocar,
        'matricula',
        '/my-enrollments'
      );
    } catch (error) {
      console.error('Erro ao enviar notificação:', error.code);
    }
  }

  res.json({ message: 'Status atualizado com sucesso' });
};
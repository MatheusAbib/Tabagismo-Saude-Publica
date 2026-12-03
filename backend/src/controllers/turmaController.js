const pool = require('../config/database');
const { turmaDentroDoFuncionamento } = require('../services/turmaService');

exports.getTurmasPorUPA = async (req, res) => {
  try {
    const { upaId } = req.params;

    if (!Number.isSafeInteger(Number(upaId)) || Number(upaId) <= 0) {
      return res.status(400).json({
        error: 'Unidade inválida.'
      });
    }

    if (
      req.userTipo === 'enfermeira' &&
      Number(req.userUpaId) !== Number(upaId)
    ) {
      return res.status(403).json({
        error: 'Acesso restrito à sua unidade.'
      });
    }
    const [rows] = await pool.execute(
      `SELECT t.*, 
              (t.vagas_totais - t.vagas_ocupadas) as vagas_disponiveis,
              CASE 
                WHEN (t.vagas_totais - t.vagas_ocupadas) > 0 THEN 'disponivel'
                ELSE 'lotado'
              END as status
       FROM turmas t 
       WHERE t.upa_id = ? 
       ORDER BY FIELD(t.dia_semana, 'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sábado'),
                t.horario`,
      [upaId]
    );
    
    res.json({ turmas: rows });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar turmas' });
  }
};

exports.atualizarVagas = async (req, res) => {
  try {
    const { turmaId, operacao } = req.body;
    
    if (operacao === 'increment') {
      await pool.execute(
        'UPDATE turmas SET vagas_ocupadas = vagas_ocupadas + 1 WHERE id = ? AND vagas_ocupadas < vagas_totais',
        [turmaId]
      );
    } else if (operacao === 'decrement') {
      await pool.execute(
        'UPDATE turmas SET vagas_ocupadas = vagas_ocupadas - 1 WHERE id = ? AND vagas_ocupadas > 0',
        [turmaId]
      );
    }
    
    res.json({ message: 'Vagas atualizadas com sucesso' });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao atualizar vagas' });
  }
};

exports.criarTurma = async (req, res) => {
  const { upaId, diaSemana, horario, vagasTotais } = req.body;
  const id = Number(upaId);
  const vagas = Number(vagasTotais ?? 4);

  if (!Number.isSafeInteger(id) || id <= 0 ||
      !Number.isSafeInteger(vagas) || vagas <= 0) {
    return res.status(400).json({ error: 'Dados da turma inválidos.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [upas] = await connection.execute(
      'SELECT horario FROM upas WHERE id = ? FOR UPDATE',
      [id]
    );

    if (!upas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'Unidade não encontrada.' });
    }

    if (!turmaDentroDoFuncionamento(upas[0].horario, diaSemana, horario)) {
      await connection.rollback();

      return res.status(400).json({
        error: 'Horário inválido ou fora do funcionamento da unidade.'
      });
    }

    const [duplicadas] = await connection.execute(
      'SELECT id FROM turmas WHERE upa_id = ? AND dia_semana = ? AND horario = ? FOR UPDATE',
      [id, diaSemana, horario]
    );

    if (duplicadas.length) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Já existe uma turma neste horário.'
      });
    }

    const [result] = await connection.execute(
      'INSERT INTO turmas (upa_id, dia_semana, horario, vagas_totais) VALUES (?, ?, ?, ?)',
      [id, diaSemana, horario, vagas]
    );

    await connection.commit();

    return res.status(201).json({
      message: 'Turma criada com sucesso',
      id: result.insertId
    });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao criar turma:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível criar a turma.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.atualizarTurma = async (req, res) => {
  const id = Number(req.params.id);
  const { diaSemana, horario, vagasTotais } = req.body;
  const vagas = Number(vagasTotais);

  if (!Number.isSafeInteger(id) || id <= 0 ||
      typeof diaSemana !== 'string' || !diaSemana.trim() ||
      typeof horario !== 'string' || !horario.trim() ||
      !Number.isSafeInteger(vagas) || vagas <= 0) {
    return res.status(400).json({ error: 'Dados da turma inválidos.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [turmas] = await connection.execute(
      'SELECT * FROM turmas WHERE id = ? FOR UPDATE',
      [id]
    );

    if (!turmas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'Turma não encontrada.' });
    }

    const turma = turmas[0];

    if (vagas < Number(turma.vagas_ocupadas)) {
      await connection.rollback();
      return res.status(409).json({
        error: 'O total de vagas não pode ser inferior às vagas ocupadas.'
      });
    }

    const mudouHorario = turma.dia_semana !== diaSemana ||
      turma.horario !== horario;

    const { possuiHistorico } = require('../services/turmaService');

    if (mudouHorario && await possuiHistorico(connection, turma)) {
      await connection.rollback();
      return res.status(409).json({
        error: 'Não é possível alterar o horário de uma turma com registros vinculados.'
      });
    }

    if (mudouHorario) {
      const [upas] = await connection.execute(
        'SELECT horario FROM upas WHERE id = ? FOR UPDATE',
        [turma.upa_id]
      );

      if (!upas.length ||
          !turmaDentroDoFuncionamento(upas[0].horario, diaSemana, horario)) {
        await connection.rollback();

        return res.status(400).json({
          error: 'Horário inválido ou fora do funcionamento da unidade.'
        });
      }
    }

    const [duplicadas] = await connection.execute(
      `SELECT id FROM turmas
       WHERE upa_id = ? AND dia_semana = ?
         AND horario = ? AND id <> ?
       FOR UPDATE`,
      [turma.upa_id, diaSemana, horario, id]
    );

    if (duplicadas.length) {
      await connection.rollback();
      return res.status(409).json({
        error: 'Já existe uma turma neste horário.'
      });
    }

    await connection.execute(
      `UPDATE turmas
       SET dia_semana = ?, horario = ?, vagas_totais = ?
       WHERE id = ?`,
      [diaSemana, horario, vagas, id]
    );

    await connection.commit();

    return res.json({ message: 'Turma atualizada com sucesso.' });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao atualizar turma:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível atualizar a turma.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.deletarTurma = async (req, res) => {
  const id = Number(req.params.id);

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({ error: 'Turma inválida.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [turmas] = await connection.execute(
      'SELECT * FROM turmas WHERE id = ? FOR UPDATE',
      [id]
    );

    if (!turmas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'Turma não encontrada.' });
    }

    const { possuiHistorico } = require('../services/turmaService');

    if (await possuiHistorico(connection, turmas[0])) {
      await connection.rollback();
      return res.status(409).json({
        error: 'Esta turma possui registros vinculados e não pode ser excluída.'
      });
    }

    await connection.execute(
      'DELETE FROM turmas WHERE id = ?',
      [id]
    );

    await connection.commit();

    return res.json({ message: 'Turma excluída com sucesso.' });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao excluir turma:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível excluir a turma.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.getTurmasDisponiveis = async (req, res) => {
  try {
    const upaId = Number(req.params.upaId);

    if (!Number.isSafeInteger(upaId) || upaId < 1) {
      return res.status(400).json({ message: 'Unidade inválida.' });
    }

    const [turmas] = await pool.query(
      `SELECT
         t.id,
         t.upa_id,
         t.dia_semana,
         t.horario,
         t.vagas_totais,
         t.vagas_ocupadas,
         GREATEST(t.vagas_totais - t.vagas_ocupadas, 0) AS vagas_disponiveis,
         CASE
           WHEN t.vagas_totais > t.vagas_ocupadas THEN 'disponivel'
           ELSE 'lotado'
         END AS status
       FROM turmas t
       WHERE t.upa_id = ?
       ORDER BY FIELD(t.dia_semana, 'Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo'),
                t.horario`,
      [upaId]
    );

    res.set('Cache-Control', 'no-store');
    res.json({ turmas });
  } catch (error) {
    console.error('Erro ao consultar turmas:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar turmas disponíveis.' });
  }
};

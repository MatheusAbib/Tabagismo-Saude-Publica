const pool = require('../config/database');
const { validarTurmas, turmaDentroDoFuncionamento } = require('../services/turmaService');

exports.searchUPA = async (req, res) => {
  try {
    const { bairro } = req.query;

    let query = 'SELECT id, nome, endereco, cep, cidade, telefone, horario FROM upas';
    let params = [];

    if (bairro && bairro.trim() !== '') {
      query += ' WHERE endereco LIKE ? OR nome LIKE ?';
      params.push(`%${bairro}%`, `%${bairro}%`);
    }

    const [rows] = await pool.execute(query, params);

    res.json({ data: rows });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar UPAs' });
  }
};

exports.getUPAs = async (req, res) => {
  try {
    const { page = 1, limit = 10, search = '' } = req.query;
    const offset = (parseInt(page) - 1) * parseInt(limit);

    let query = 'SELECT id, nome, endereco, cep, cidade, telefone, horario FROM upas';
    let countQuery = 'SELECT COUNT(*) as total FROM upas';
    let params = [];

    if (search && search.trim() !== '') {
      const whereClause = ' WHERE nome LIKE ? OR endereco LIKE ? OR cidade LIKE ?';
      query += whereClause;
      countQuery += whereClause;
      const searchParam = `%${search}%`;
      params = [searchParam, searchParam, searchParam];
    }

    query += ' ORDER BY nome LIMIT ? OFFSET ?';
    params.push(parseInt(limit), offset);

    const [rows] = await pool.execute(query, params);

    let total = 0;
    if (search && search.trim() !== '') {
      const [countResult] = await pool.execute(countQuery, params.slice(0, 3));
      total = countResult[0].total;
    } else {
      const [countResult] = await pool.execute('SELECT COUNT(*) as total FROM upas');
      total = countResult[0].total;
    }

    res.json({
      upas: rows,
      total: total,
      totalPages: Math.ceil(total / parseInt(limit)),
      currentPage: parseInt(page)
    });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar UPAs' });
  }
};

exports.criarUPAComTurmas = async (req, res) => {
  const { nome, endereco, cep, cidade, telefone, horario, turmas = [] } = req.body;

  if (!nome || !endereco || !cidade || !horario) {
    return res.status(400).json({ error: 'Dados da unidade inválidos.' });
  }

  const erro = validarTurmas(horario, turmas);

  if (erro) {
    return res.status(400).json({ error: erro });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [result] = await connection.execute(
      'INSERT INTO upas (nome, endereco, cep, cidade, telefone, horario) VALUES (?, ?, ?, ?, ?, ?)',
      [nome, endereco, cep || null, cidade, telefone || null, horario]
    );

    const upaId = result.insertId;

    for (const turma of turmas) {
      await connection.execute(
        'INSERT INTO turmas (upa_id, dia_semana, horario, vagas_totais) VALUES (?, ?, ?, ?)',
        [upaId, turma.dia_semana, turma.horario, Number(turma.vagas_totais ?? 4)]
      );
    }

    await connection.commit();

    return res.status(201).json({
      message: 'UPA criada com sucesso',
      id: upaId
    });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao criar UPA:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível criar a unidade.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.atualizarUPAComTurmas = async (req, res) => {
  const id = Number(req.params.id);
  const { nome, endereco, cep, cidade, telefone, horario, turmas } = req.body;

  if (!Number.isSafeInteger(id) || id <= 0 ||
      !nome || !endereco || !cidade ||
      (turmas !== undefined && !Array.isArray(turmas))) {
    return res.status(400).json({ error: 'Dados da unidade inválidos.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [upas] = await connection.execute(
      'SELECT id, horario FROM upas WHERE id = ? FOR UPDATE',
      [id]
    );

    if (!upas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'UPA não encontrada.' });
    }

    const [turmasCadastradas] = await connection.execute(
      'SELECT id, dia_semana, horario FROM turmas WHERE upa_id = ? AND vagas_ocupadas > 0 FOR UPDATE',
      [id]
    );

    if (turmasCadastradas.length > 0) {
      if ((horario || null) !== (upas[0].horario || null)) {
        await connection.rollback();

        return res.status(409).json({
          error: 'Não é possível alterar o funcionamento de uma unidade com pacientes matriculados em turmas.'
        });
      }

      if (Array.isArray(turmas)) {
        const preservadas = turmasCadastradas.every(existente =>
          turmas.some(turma =>
            turma.dia_semana === existente.dia_semana &&
            turma.horario === existente.horario
          )
        );

        if (!preservadas) {
          await connection.rollback();

          return res.status(409).json({
            error: 'Não é possível remover ou alterar os dias e horários das turmas com pacientes matriculados.'
          });
        }
      }
    }

    if (Array.isArray(turmas) &&
        turmas.some(turma => !turma || typeof turma !== 'object')) {
      await connection.rollback();
      return res.status(400).json({ error: 'Dados de turma inválidos.' });
    }

    if (!Array.isArray(turmas) && horario !== upas[0].horario) {
      const [existentes] = await connection.execute(
        'SELECT dia_semana, horario FROM turmas WHERE upa_id = ? FOR UPDATE',
        [id]
      );

      if (existentes.some(turma =>
        !turmaDentroDoFuncionamento(horario, turma.dia_semana, turma.horario)
      )) {
        await connection.rollback();

        return res.status(400).json({
          error: 'Existem turmas fora do novo funcionamento da unidade.'
        });
      }
    }

    await connection.execute(
      `UPDATE upas
       SET nome = ?, endereco = ?, cep = ?, cidade = ?,
           telefone = ?, horario = ?
       WHERE id = ?`,
      [nome, endereco, cep || null, cidade,
       telefone || null, horario || null, id]
    );

    if (Array.isArray(turmas)) {
      const [existentes] = await connection.execute(
        'SELECT * FROM turmas WHERE upa_id = ? ORDER BY id FOR UPDATE',
        [id]
      );

      const chave = (dia, hora) => `${dia}|${hora}`;

      const mapa = new Map(
        existentes.map(t => [chave(t.dia_semana, t.horario), t])
      );

      if (mapa.size !== existentes.length) {
        await connection.rollback();
        return res.status(409).json({
          error: 'Existem horários duplicados nesta unidade.'
        });
      }

      const recebidas = new Set();

      for (const turma of turmas) {
        const dia = turma.dia_semana;
        const hora = turma.horario;
        const vagas = Number(turma.vagas_totais ?? 4);
        const identificador = chave(dia, hora);

        if (typeof dia !== 'string' || !dia.trim() ||
            typeof hora !== 'string' || !hora.trim() ||
            !Number.isSafeInteger(vagas) || vagas <= 0 ||
            recebidas.has(identificador)) {
          await connection.rollback();

          return res.status(400).json({
            error: 'Dados de turma inválidos ou horários duplicados.'
          });
        }

        recebidas.add(identificador);

        const existente = mapa.get(identificador);

        if ((!existente || horario !== upas[0].horario) &&
            !turmaDentroDoFuncionamento(horario, dia, hora)) {
          await connection.rollback();

          return res.status(400).json({
            error: `O horário ${hora} de ${dia} está inválido ou fora do funcionamento da unidade.`
          });
        }

        if (existente) {
          if (vagas < Number(existente.vagas_ocupadas)) {
            await connection.rollback();

            return res.status(409).json({
              error: 'O total de vagas não pode ser inferior às vagas ocupadas.'
            });
          }

          await connection.execute(
            'UPDATE turmas SET vagas_totais = ? WHERE id = ?',
            [vagas, existente.id]
          );
        } else {
          await connection.execute(
            `INSERT INTO turmas
             (upa_id, dia_semana, horario, vagas_totais, vagas_ocupadas)
             VALUES (?, ?, ?, ?, 0)`,
            [id, dia, hora, vagas]
          );
        }
      }

      const { possuiHistorico } = require('../services/turmaService');

      for (const existente of existentes) {
        const identificador = chave(
          existente.dia_semana,
          existente.horario
        );

        if (recebidas.has(identificador)) continue;

        if (await possuiHistorico(connection, existente)) {
          await connection.rollback();

          return res.status(409).json({
            error: 'Não é possível remover ou alterar o horário de uma turma com registros vinculados.'
          });
        }

        await connection.execute(
          'DELETE FROM turmas WHERE id = ?',
          [existente.id]
        );
      }
    }

    await connection.commit();

    return res.json({ message: 'UPA atualizada com sucesso.' });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao atualizar UPA:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível atualizar a unidade.'
    });
  } finally {
    if (connection) connection.release();
  }
};

exports.getUPAsLista = async (req, res) => {
  try {
    const [rows] = await pool.execute('SELECT id, nome FROM upas ORDER BY nome');
    res.json(rows);
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar lista de UPAs' });
  }
};

exports.getUPAById = async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.execute(
      'SELECT id, nome, endereco, cep, cidade, telefone, horario FROM upas WHERE id = ?',
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'UPA não encontrada' });
    }

    res.json(rows[0]);
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar UPA' });
  }
};

exports.criarUPA = async (req, res) => {
  try {
    const { nome, endereco, cep, cidade, telefone, horario } = req.body;

    if (!nome || !endereco || !cidade) {
      return res.status(400).json({ message: 'Nome, endereço e cidade são obrigatórios' });
    }

    const [result] = await pool.execute(
      'INSERT INTO upas (nome, endereco, cep, cidade, telefone, horario) VALUES (?, ?, ?, ?, ?, ?)',
      [nome, endereco, cep || null, cidade, telefone || null, horario || null]
    );

    res.status(201).json({
      message: 'UPA criada com sucesso',
      id: result.insertId
    });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao criar UPA' });
  }
};

exports.atualizarUPA = async (req, res) => {
  try {
    const { id } = req.params;
    const { nome, endereco, cep, cidade, telefone, horario } = req.body;

    if (!nome || !endereco || !cidade) {
      return res.status(400).json({ message: 'Nome, endereço e cidade são obrigatórios' });
    }

    const [result] = await pool.execute(
      'UPDATE upas SET nome = ?, endereco = ?, cep = ?, cidade = ?, telefone = ?, horario = ? WHERE id = ?',
      [nome, endereco, cep || null, cidade, telefone || null, horario || null, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'UPA não encontrada' });
    }

    res.json({ message: 'UPA atualizada com sucesso' });
  } catch (error) {
    console.error('Falha na operação:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao atualizar UPA' });
  }
};

exports.deletarUPA = async (req, res) => {
  const id = Number(req.params.id);

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({ error: 'Unidade inválida.' });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [upas] = await connection.execute(
      'SELECT id FROM upas WHERE id = ? FOR UPDATE',
      [id]
    );

    if (!upas.length) {
      await connection.rollback();
      return res.status(404).json({ error: 'UPA não encontrada.' });
    }

    const tabelas = [
      'matriculas',
      'acompanhamentos',
      'turmas_concluidas',
      'prontuario_registros',
      'enfermeiros',
      'turmas'
    ];

    for (const tabela of tabelas) {
      const [registros] = await connection.execute(
        `SELECT id FROM ${tabela}
         WHERE upa_id = ? LIMIT 1 FOR UPDATE`,
        [id]
      );

      if (registros.length) {
        await connection.rollback();

        return res.status(409).json({
          error: 'Esta unidade possui registros vinculados e não pode ser excluída.'
        });
      }
    }

    await connection.execute(
      'DELETE FROM upas WHERE id = ?',
      [id]
    );

    await connection.commit();

    return res.json({ message: 'UPA excluída com sucesso.' });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error('Erro ao excluir UPA:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível excluir a unidade.'
    });
  } finally {
    if (connection) connection.release();
  }
};

const pool = require('../config/database');
const bcrypt = require('bcryptjs');
const notificacaoController = require('./notificacaoController');


exports.getStats = async (req, res) => {
  try {
    const [totalUsuarios] = await pool.execute("SELECT COUNT(*) as total FROM usuarios WHERE tipo_usuario IN ('comum', 'admin')");
    const [totalEnfermeiras] = await pool.execute("SELECT COUNT(*) as total FROM enfermeiros");
    const [totalMatriculas] = await pool.execute('SELECT COUNT(*) as total FROM matriculas');
    const [totalUPAs] = await pool.execute('SELECT COUNT(*) as total FROM upas');
    const [totalRegistrosSintomas] = await pool.execute('SELECT COUNT(*) as total FROM sintomas_diarios');
    
    res.json({
      totalUsuarios: totalUsuarios[0].total,
      totalEnfermeiras: totalEnfermeiras[0].total,
      totalMatriculas: totalMatriculas[0].total,
      totalUPAs: totalUPAs[0].total,
      totalRegistrosSintomas: totalRegistrosSintomas[0].total,
    });
  } catch (error) {
    console.error('Erro ao buscar estatísticas:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};


exports.getUsuarioDetalhes = async (req, res) => {
  try {
    const { id } = req.params;
    
    const [usuario] = await pool.execute(
      'SELECT id, nome_completo, sexo, data_nascimento, idade, email, cpf, telefone, score_fagestrom, stop_date, target_days, cigarros_por_dia, valor_carteira, is_admin, created_at FROM usuarios WHERE id = ?',
      [id]
    );
    
    if (usuario.length === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado' });
    }
    
    const [sintomas] = await pool.execute(
      'SELECT data, ansiedade, irritabilidade, insonia, fome, dificuldade_concentracao, vontade_fumar FROM sintomas_diarios WHERE usuario_id = ? ORDER BY data DESC LIMIT 30',
      [id]
    );
    
    const [matricula] = await pool.execute(
      'SELECT id, upa_nome, turma_horario, segunda_opcao_turma, status, escolaridade, score_fagestrom, medicamento, comorbidades, created_at FROM matriculas WHERE usuario_id = ? ORDER BY created_at DESC LIMIT 1',
      [id]
    );
    
    res.json({
      usuario: usuario[0],
      sintomas: sintomas,
      matricula: matricula.length > 0 ? matricula[0] : null
    });
  } catch (error) {
    console.error('Erro ao buscar detalhes do usuário:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getUsuarios = async (req, res) => {
  try {
    const [usuarios] = await pool.execute(
      'SELECT id, nome_completo, email, telefone, is_admin, created_at FROM usuarios WHERE tipo_usuario IN ("comum", "admin") ORDER BY id DESC'
    );
    res.json({ usuarios });
  } catch (error) {
    console.error('Erro ao buscar usuários:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.atualizarUsuario = async (req, res) => {
  try {
    const { id } = req.params;
    const { nomeCompleto, sexo, email, telefone, dataNascimento, idade } = req.body;
    
    
    const [result] = await pool.execute(
      'UPDATE usuarios SET nome_completo = ?, sexo = ?, email = ?, telefone = ? WHERE id = ?',
      [nomeCompleto, sexo, email, telefone, id]
    );
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado' });
    }
    
    res.json({ message: 'Usuário atualizado com sucesso' });
  } catch (error) {
    console.error('Erro ao atualizar usuário:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getUsuariosPaginados = async (req, res) => {
  try {
    const page = Math.min(100000, Math.max(1, parseInt(req.query.page, 10) || 1));
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit, 10) || 10));
    const search = String(req.query.search || '').trim().slice(0, 150);
    const offset = (page - 1) * limit;

    let query = `SELECT id, nome_completo, email, telefone, is_admin, created_at 
                 FROM usuarios WHERE tipo_usuario IN ('comum', 'admin')`;
    let countQuery = `SELECT COUNT(*) as total FROM usuarios WHERE tipo_usuario IN ('comum', 'admin')`;
    let params = [];
    let countParams = [];

    if (search) {
      query += ` AND (nome_completo LIKE ? OR email LIKE ? OR cpf LIKE ?)`;
      countQuery += ` AND (nome_completo LIKE ? OR email LIKE ? OR cpf LIKE ?)`;
      const searchParam = `%${search}%`;
      params.push(searchParam, searchParam, searchParam);
      countParams.push(searchParam, searchParam, searchParam);
    }

    query += ` ORDER BY id DESC LIMIT ${parseInt(limit)} OFFSET ${parseInt(offset)}`;

    const [rows] = await pool.query(query, params);
    const [countResult] = await pool.execute(countQuery, countParams);
    const total = countResult[0].total;

    res.json({
      usuarios: rows,
      total: total,
      totalPages: Math.ceil(total / limit),
      currentPage: page
    });
  } catch (error) {
    console.error('Erro ao buscar usuários paginados:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getAdminDashboardStats = async (req, res) => {
  try {
    const [totalUsuarios] = await pool.execute("SELECT COUNT(*) as total FROM usuarios");
    const [totalEnfermeiras] = await pool.execute("SELECT COUNT(*) as total FROM enfermeiros");
    const [totalMatriculas] = await pool.execute('SELECT COUNT(*) as total FROM matriculas');
    const [totalUPAs] = await pool.execute('SELECT COUNT(*) as total FROM upas');
    const [totalRegistrosSintomas] = await pool.execute('SELECT COUNT(*) as total FROM sintomas_diarios');
    
    const [maiores18] = await pool.execute('SELECT COUNT(*) as total FROM usuarios WHERE idade >= 18');
    const [menores18] = await pool.execute('SELECT COUNT(*) as total FROM usuarios WHERE idade < 18');
    
    const [usuariosComCancer] = await pool.execute('SELECT COUNT(DISTINCT usuario_id) as total FROM matriculas WHERE comorbidades LIKE "%cancer%" AND comorbidades NOT LIKE "%nenhum%"');
    const [usuariosComCardiovascular] = await pool.execute('SELECT COUNT(DISTINCT usuario_id) as total FROM matriculas WHERE comorbidades LIKE "%cardiovascular%" AND comorbidades NOT LIKE "%nenhum%"');
    
    const [mediaScoreFagestrom] = await pool.execute('SELECT AVG(score_fagestrom) as media FROM matriculas');
    
    const [distribuicaoSexo] = await pool.execute('SELECT sexo, COUNT(*) as total FROM usuarios GROUP BY sexo');
    
    const [distribuicaoEscolaridade] = await pool.execute('SELECT escolaridade, COUNT(*) as total FROM matriculas GROUP BY escolaridade');
    
    const [usuariosPorMes] = await pool.execute('SELECT DATE_FORMAT(created_at, "%Y-%m") as mes, COUNT(*) as total FROM matriculas GROUP BY DATE_FORMAT(created_at, "%Y-%m") ORDER BY mes DESC LIMIT 6');
    
    const [matriculasPorAno] = await pool.execute('SELECT YEAR(created_at) AS ano, COUNT(*) AS total FROM matriculas GROUP BY YEAR(created_at) ORDER BY ano DESC');
    const indicadoresAssistenciais = await require('../services/indicadoresService').obterIndicadores();
    const evolucaoClinica = await require('../services/evolucaoClinicaService').obterEvolucaoClinica();
    const comparativoUPAs = await require('../services/comparativoUPAsService').obterComparativoUPAs();

    res.set('Cache-Control', 'no-store, private');

    res.json({
      indicadoresAssistenciais,
      relatorioClinico: await require('../services/relatorioClinicoService').obterRelatorio(),
      evolucaoClinica,
      comparativoUPAs,
      totalUsuarios: totalUsuarios[0].total,
      totalEnfermeiras: totalEnfermeiras[0].total,
      totalMatriculas: totalMatriculas[0].total,
      totalUPAs: totalUPAs[0].total,
      totalRegistrosSintomas: totalRegistrosSintomas[0].total,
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
    console.error('Erro ao buscar estatísticas do dashboard:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível consultar os indicadores.' });
  }
};


exports.getUPAs = async (req, res) => {
  try {
    const page = Math.min(100000, Math.max(1, parseInt(req.query.page, 10) || 1));
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit, 10) || 10));
    const search = String(req.query.search || '').trim().slice(0, 150);
    const offset = (page - 1) * limit;

    let query = `SELECT * FROM upas`;
    let countQuery = `SELECT COUNT(*) as total FROM upas`;
    let params = [];
    let countParams = [];

    if (search) {
      query += ` WHERE nome LIKE ? OR endereco LIKE ? OR cidade LIKE ?`;
      countQuery += ` WHERE nome LIKE ? OR endereco LIKE ? OR cidade LIKE ?`;
      const searchParam = `%${search}%`;
      params.push(searchParam, searchParam, searchParam);
      countParams.push(searchParam, searchParam, searchParam);
    }

    query += ` ORDER BY id DESC LIMIT ${parseInt(limit)} OFFSET ${parseInt(offset)}`;

    const [rows] = await pool.query(query, params);
    const [countResult] = await pool.execute(countQuery, countParams);
    const total = countResult[0].total;

    res.json({
      upas: rows,
      total: total,
      totalPages: Math.ceil(total / limit),
      currentPage: page
    });
  } catch (error) {
    console.error('Erro ao buscar UPAs:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.criarUPA = async (req, res) => {
  try {
    const { nome, endereco, cidade, telefone, horario } = req.body;
    
    const [result] = await pool.execute(
      'INSERT INTO upas (nome, endereco, cidade, telefone, horario) VALUES (?, ?, ?, ?, ?)',
      [nome, endereco, cidade, telefone, horario]
    );
    
    res.json({ message: 'UPA criada com sucesso', id: result.insertId });
  } catch (error) {
    console.error('Erro ao criar UPA:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.atualizarUPA = async (req, res) => {
  const id = Number(req.params.id);
  const { nome, endereco, cidade, telefone, horario } = req.body;

  if (!Number.isSafeInteger(id) || id <= 0) {
    return res.status(400).json({ error: 'Unidade inválida.' });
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

    const [turmas] = await connection.execute(
      'SELECT id FROM turmas WHERE upa_id = ? AND vagas_ocupadas > 0 FOR UPDATE',
      [id]
    );

    const novoHorario = horario === undefined
      ? upas[0].horario
      : horario || null;

    if (turmas.length && novoHorario !== upas[0].horario) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Não é possível alterar o funcionamento de uma unidade com pacientes matriculados em turmas.'
      });
    }

    await connection.execute(
      'UPDATE upas SET nome = ?, endereco = ?, cidade = ?, telefone = ?, horario = ? WHERE id = ?',
      [nome, endereco, cidade, telefone, novoHorario, id]
    );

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

exports.getEnfermeiras = async (req, res) => {
  try {
    const [enfermeiras] = await pool.execute(
      `SELECT e.id, e.nome_completo, e.email, e.telefone, e.cpf, e.upa_id, up.nome as upa_nome, e.tipo_usuario 
       FROM enfermeiros e
       LEFT JOIN upas up ON e.upa_id = up.id 
       ORDER BY e.id DESC`
    );
    res.json({ enfermeiras });
  } catch (error) {
    console.error('Erro ao buscar enfermeiras:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

const normalizarCpfEnfermeira = valor => {
  if (typeof valor !== 'string') return null;

  const texto = valor.trim();

  if (!/^(\d{11}|\d{3}\.\d{3}\.\d{3}-\d{2})$/.test(texto)) {
    return null;
  }

  const cpf = texto.replace(/\D/g, '');

  if (/^(\d)\1{10}$/.test(cpf)) return null;

  const digitos = cpf.split('').map(Number);

  for (let tamanho = 9; tamanho <= 10; tamanho++) {
    let soma = 0;

    for (let i = 0; i < tamanho; i++) {
      soma += digitos[i] * (tamanho + 1 - i);
    }

    const resto = soma % 11;
    const verificador = resto < 2 ? 0 : 11 - resto;

    if (digitos[tamanho] !== verificador) return null;
  }

  return cpf;
};

exports.criarEnfermeira = async (req, res) => {
  try {
    const { nomeCompleto, email, senha, telefone, cpf: cpfRecebido, upaId } = req.body;
    const cpf = normalizarCpfEnfermeira(cpfRecebido);

    if (!cpf) {
      return res.status(400).json({ error: 'CPF inválido' });
    }
    
    
    if (cpf) {
      const [existing] = await pool.execute(
        "SELECT id FROM enfermeiros WHERE REPLACE(REPLACE(TRIM(cpf), '.', ''), '-', '') = ?",
        [cpf]
      );
      if (existing.length > 0) {
        return res.status(409).json({ error: 'CPF já cadastrado' });
      }
    }
    
    const [emailExists] = await pool.execute(
      'SELECT id FROM enfermeiros WHERE email = ?',
      [email]
    );
    if (emailExists.length > 0) {
      return res.status(409).json({ error: 'Email já cadastrado' });
    }
    
    const hashedPassword = await bcrypt.hash(senha, 10);
    
    const [result] = await pool.execute(
      'INSERT INTO enfermeiros (nome_completo, email, senha, telefone, cpf, upa_id, tipo_usuario) VALUES (?, ?, ?, ?, ?, ?, "enfermeira")',
      [nomeCompleto, email, hashedPassword, telefone, cpf, upaId || null]
    );
    
    res.json({ message: 'Enfermeira criada com sucesso', id: result.insertId });
  } catch (error) {
    console.error('Erro ao criar enfermeira:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.atualizarEnfermeira = async (req, res) => {
  try {
    const { id } = req.params;
    const { nomeCompleto, email, telefone, cpf: cpfRecebido, upaId } = req.body;
    const cpf = normalizarCpfEnfermeira(cpfRecebido);

    if (!cpf) {
      return res.status(400).json({ error: 'CPF inválido' });
    }
    
    if (cpf) {
      const [existing] = await pool.execute(
        "SELECT id FROM enfermeiros WHERE REPLACE(REPLACE(TRIM(cpf), '.', ''), '-', '') = ? AND id != ?",
        [cpf, id]
      );
      if (existing.length > 0) {
        return res.status(409).json({ error: 'CPF já cadastrado para outra enfermeira' });
      }
    }
    
    const [emailExists] = await pool.execute(
      'SELECT id FROM enfermeiros WHERE email = ? AND id != ?',
      [email, id]
    );
    if (emailExists.length > 0) {
      return res.status(409).json({ error: 'Email já cadastrado para outra enfermeira' });
    }
    
    const [result] = await pool.execute(
      'UPDATE enfermeiros SET nome_completo = ?, email = ?, telefone = ?, cpf = ?, upa_id = ? WHERE id = ?',
      [nomeCompleto, email, telefone, cpf, upaId, id]
    );
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Enfermeira não encontrada' });
    }
    
    res.json({ message: 'Enfermeira atualizada com sucesso' });
  } catch (error) {
    console.error('Erro ao atualizar enfermeira:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.deletarEnfermeira = async (req, res) => {
  try {
    const { id } = req.params;
    
    const [result] = await pool.execute('DELETE FROM enfermeiros WHERE id = ?', [id]);
    
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Enfermeira não encontrada' });
    }
    
    res.json({ message: 'Enfermeira deletada com sucesso' });
  } catch (error) {
    console.error('Erro ao deletar enfermeira:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.getUPAsParaEnfermeira = async (req, res) => {
  try {
    const [upas] = await pool.execute('SELECT id, nome FROM upas ORDER BY nome');
    res.json({ upas });
  } catch (error) {
    console.error('Erro ao buscar UPAs:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};

exports.atualizarMatricula = require('./matriculaController').atualizarStatusMatricula;

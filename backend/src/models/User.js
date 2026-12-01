const pool = require('../config/database');
const bcrypt = require('bcryptjs');

class User {
  static async create(userData) {
    const { nomeCompleto, sexo, dataNascimento, idade, email, senha, cpf, telefone } = userData;
    const hashedPassword = await bcrypt.hash(senha, 10);
    
    const [result] = await pool.execute(
      'INSERT INTO usuarios (nome_completo, sexo, data_nascimento, idade, email, senha, cpf, telefone) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [nomeCompleto, sexo || null, dataNascimento ? dataNascimento.split('T')[0] : null, idade ?? null, email, hashedPassword, cpf, telefone || null]
    );
    
    return result.insertId;
  }

  static async findByEmail(email) {
    const [rows] = await pool.execute(`
      SELECT 
        u.id,
        u.nome_completo,
        u.sexo,
        u.data_nascimento,
        u.idade,
        u.email,
        u.senha,
        u.cpf,
        u.telefone,
        u.score_fagestrom, u.data_fagerstrom,
        u.stop_date,
        u.target_days,
        u.cigarros_por_dia,
        u.valor_carteira,
        u.is_admin,
        u.created_at
      FROM usuarios u
      WHERE u.email = ?
    `, [email]);

    return rows[0];
  }

  static async findById(id) {
    const [rows] = await pool.execute(
      "SELECT id, nome_completo, sexo, DATE_FORMAT(data_nascimento, '%Y-%m-%d') AS data_nascimento, idade, email, cpf, telefone, score_fagestrom, data_fagerstrom, stop_date, target_days, cigarros_por_dia, valor_carteira, is_admin, created_at FROM usuarios WHERE id = ?",
      [id]
    );
    return rows[0];
  }

  static async findByCpf(cpf) {
    const [rows] = await pool.execute(
      'SELECT id, nome_completo, email, cpf FROM usuarios WHERE cpf = ?',
      [cpf]
    );
    return rows[0] || null;
  }

  static async update(id, userData) {
    const { nomeCompleto, sexo, email, telefone } = userData;
    const [result] = await pool.execute(
      'UPDATE usuarios SET nome_completo = ?, sexo = ?, email = ?, telefone = ? WHERE id = ?',
      [nomeCompleto, sexo, email, telefone, id]
    );
    
    return result.affectedRows;
  }

  static async updatePassword(id, newPassword) {
    const hashedPassword = await bcrypt.hash(newPassword, 10);
    const [result] = await pool.execute(
      'UPDATE usuarios SET senha = ? WHERE id = ?',
      [hashedPassword, id]
    );
    
    return result.affectedRows;
  }

  static async updateTipoUsuario(id, tipoUsuario, upaId = null) {
    console.log('updateTipoUsuario não está mais disponível para usuarios comuns');
    return 0;
  }
}

module.exports = User;
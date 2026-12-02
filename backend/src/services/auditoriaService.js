const pool = require('../config/database');

async function identificarResponsavel(req) {
  if (req.userTable === 'usuarios' && req.userTipo === 'admin') {
    const [rows] = await pool.execute(
      `SELECT id, nome_completo
       FROM usuarios
       WHERE id = ? AND is_admin = 1`,
      [req.userId]
    );

    if (!rows.length) return null;

    return {
      id: rows[0].id,
      tipo: 'administrador',
      nome: rows[0].nome_completo,
      upaId: null,
      upaNome: null
    };
  }

  if (req.userTable === 'enfermeiros' && req.userTipo === 'enfermeira') {
    const [rows] = await pool.execute(
      `SELECT e.id, e.nome_completo, e.upa_id, u.nome AS upa_nome
       FROM enfermeiros e
       LEFT JOIN upas u ON u.id = e.upa_id
       WHERE e.id = ? AND e.tipo_usuario = 'enfermeira'`,
      [req.userId]
    );

    if (!rows.length) return null;

    return {
      id: rows[0].id,
      tipo: 'enfermeira',
      nome: rows[0].nome_completo,
      upaId: rows[0].upa_id,
      upaNome: rows[0].upa_nome
    };
  }

  return null;
}

function validarId(valor) {
  const id = Number(valor);

  return Number.isSafeInteger(id) &&
    id > 0 &&
    id <= 2147483647
    ? id
    : null;
}

async function registrar({
  responsavel,
  acao,
  entidade,
  entidadeId = null,
  descricao,
  resultado,
  upaId = null,
  upaNome = null
}) {
  await pool.execute(
    `INSERT INTO auditoria (
       responsavel_id,
       responsavel_tipo,
       responsavel_nome,
       upa_id,
       upa_nome,
       acao,
       entidade,
       entidade_id,
       descricao,
       resultado
     ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      responsavel.id,
      responsavel.tipo,
      responsavel.nome,
      upaId ?? responsavel.upaId ?? null,
      upaNome ?? responsavel.upaNome ?? null,
      acao,
      entidade,
      validarId(entidadeId),
      descricao,
      resultado
    ]
  );
}

module.exports = {
  identificarResponsavel,
  registrar,
  validarId
};
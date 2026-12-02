const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const pool = require('../config/database');
const { enviarRecuperacaoSenha } = require('../services/emailService');

const mensagemGenerica = 'Se o e-mail estiver cadastrado, você receberá as instruções para redefinir sua senha.';

const hash = valor =>
  crypto.createHash('sha256').update(String(valor)).digest('hex');

const credencial = usuario =>
  hash(JSON.stringify([usuario.email, usuario.senha]));

const limites = new Map();

function permitir(chave, maximo, janela) {
  const agora = Date.now();

  for (const [id, item] of limites) {
    if (item.expira <= agora) limites.delete(id);
  }

  let item = limites.get(chave);

  if (!item) {
    if (limites.size >= 20000) return false;
    item = { total: 0, expira: agora + janela };
    limites.set(chave, item);
  }

  if (item.total >= maximo) return false;

  item.total++;
  return true;
}

function senhaValida(senha) {
  return typeof senha === 'string' &&
    senha.length >= 6 &&
    Buffer.byteLength(senha, 'utf8') <= 72 &&
    /[A-Z]/.test(senha) &&
    /[a-z]/.test(senha) &&
    /[0-9]/.test(senha) &&
    /[^A-Za-z0-9\s]/.test(senha);
}

async function localizarUsuario(email) {
  for (const tabela of ['usuarios', 'enfermeiros']) {
    const [rows] = await pool.execute(
      `SELECT id, email FROM ${tabela} WHERE email = ? LIMIT 2`,
      [email]
    );

    if (rows.length > 1) return null;

    if (rows.length === 1) {
      return { ...rows[0], tabela };
    }
  }

  return null;
}

async function processarSolicitacao(email) {
  let db;
  let tokenHash;

  try {
    const conta = await localizarUsuario(email);
    if (!conta) return;

    db = await pool.getConnection();
    await db.beginTransaction();

    const [usuarios] = await db.execute(
      `SELECT id, email, senha FROM ${conta.tabela} WHERE id = ? FOR UPDATE`,
      [conta.id]
    );

    const usuario = usuarios[0];

    if (!usuario || usuario.email !== conta.email) {
      await db.rollback();
      return;
    }

    const [recentes] = await db.execute(
      `SELECT id FROM recuperacao_senha
       WHERE tabela_usuario = ? AND usuario_id = ?
       AND criado_em >= DATE_SUB(NOW(), INTERVAL 60 SECOND)
       LIMIT 1`,
      [conta.tabela, conta.id]
    );

    if (recentes.length) {
      await db.rollback();
      return;
    }

    const token = crypto.randomBytes(32).toString('hex');
    tokenHash = hash(token);

    await db.execute(
      `UPDATE recuperacao_senha
       SET utilizado_em = NOW()
       WHERE tabela_usuario = ? AND usuario_id = ?
       AND utilizado_em IS NULL`,
      [conta.tabela, conta.id]
    );

    await db.execute(
      `INSERT INTO recuperacao_senha
       (usuario_id, tabela_usuario, token_hash, credencial_hash, expira_em)
       VALUES (?, ?, ?, ?, DATE_ADD(NOW(), INTERVAL 30 MINUTE))`,
      [conta.id, conta.tabela, tokenHash, credencial(usuario)]
    );

    await db.commit();
    db.release();
    db = null;

    try {
      await enviarRecuperacaoSenha(usuario.email, token);
    } catch (error) {
      await pool.execute(
        'UPDATE recuperacao_senha SET utilizado_em = NOW() WHERE token_hash = ?',
        [tokenHash]
      );

      console.error('Falha no envio da recuperação:', error.code || error.name);
    }
  } catch (error) {
    if (db) await db.rollback().catch(() => {});
    console.error('Falha ao processar recuperação:', error.code || error.name);
  } finally {
    if (db) db.release();
  }
}

exports.solicitar = async (req, res) => {
  res.set('Cache-Control', 'no-store');

  const email = typeof req.body?.email === 'string'
    ? req.body.email.trim().toLowerCase()
    : '';

  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return res.status(400).json({
      error: 'Informe um e-mail válido.'
    });
  }

  if (!permitir(`solicitar:${req.ip}`, 15, 15 * 60 * 1000)) {
    return res.status(429).json({
      error: 'Muitas solicitações. Tente novamente mais tarde.'
    });
  }

  if (!permitir(`email:${hash(email)}`, 3, 15 * 60 * 1000)) {
    return res.json({ success: true, message: mensagemGenerica });
  }

  res.json({ success: true, message: mensagemGenerica });

  void processarSolicitacao(email);
};

exports.validar = async (req, res) => {
  res.set('Cache-Control', 'no-store');

  if (!permitir(`validar:${req.ip}`, 30, 15 * 60 * 1000)) {
    return res.status(429).json({
      error: 'Muitas tentativas. Tente novamente mais tarde.'
    });
  }

  const token = req.body?.token;

  if (typeof token !== 'string' || !/^[a-f0-9]{64}$/.test(token)) {
    return res.status(400).json({ error: 'Link inválido ou expirado.' });
  }

  try {
    const [rows] = await pool.execute(
      `SELECT usuario_id, tabela_usuario, credencial_hash
       FROM recuperacao_senha
       WHERE token_hash = ? AND utilizado_em IS NULL
       AND expira_em > NOW()`,
      [hash(token)]
    );

    const registro = rows[0];

    if (!registro || !['usuarios', 'enfermeiros'].includes(registro.tabela_usuario)) {
      return res.status(400).json({ error: 'Link inválido ou expirado.' });
    }

    const [usuarios] = await pool.execute(
      `SELECT email, senha FROM ${registro.tabela_usuario} WHERE id = ?`,
      [registro.usuario_id]
    );

    if (!usuarios.length || credencial(usuarios[0]) !== registro.credencial_hash) {
      return res.status(400).json({ error: 'Link inválido ou expirado.' });
    }

    return res.json({ success: true });
  } catch (error) {
    return res.status(500).json({
      error: 'Não foi possível validar o link.'
    });
  }
};

exports.redefinir = async (req, res) => {
  res.set('Cache-Control', 'no-store');

  if (!permitir(`redefinir:${req.ip}`, 15, 15 * 60 * 1000)) {
    return res.status(429).json({
      error: 'Muitas tentativas. Tente novamente mais tarde.'
    });
  }

  const { token, senha } = req.body || {};

  if (typeof token !== 'string' || !/^[a-f0-9]{64}$/.test(token)) {
    return res.status(400).json({ error: 'Link inválido ou expirado.' });
  }

  if (!senhaValida(senha)) {
    return res.status(400).json({
      error: 'A senha deve possuir pelo menos 6 caracteres, incluindo maiúscula, minúscula, número e caractere especial.'
    });
  }

  let db;

  try {
    const tokenHash = hash(token);

    const [referencias] = await pool.execute(
      `SELECT usuario_id, tabela_usuario
       FROM recuperacao_senha
       WHERE token_hash = ? AND utilizado_em IS NULL
       AND expira_em > NOW()`,
      [tokenHash]
    );

    const referencia = referencias[0];

    if (!referencia || !['usuarios', 'enfermeiros'].includes(referencia.tabela_usuario)) {
      return res.status(400).json({ error: 'Link inválido ou expirado.' });
    }

    const novaSenha = await bcrypt.hash(senha, 10);

    db = await pool.getConnection();
    await db.beginTransaction();

    const [usuarios] = await db.execute(
      `SELECT id, email, senha FROM ${referencia.tabela_usuario}
       WHERE id = ? FOR UPDATE`,
      [referencia.usuario_id]
    );

    const [registros] = await db.execute(
      `SELECT id, credencial_hash FROM recuperacao_senha
       WHERE token_hash = ? AND utilizado_em IS NULL
       AND expira_em > NOW() FOR UPDATE`,
      [tokenHash]
    );

    const usuario = usuarios[0];
    const registro = registros[0];

    if (!usuario || !registro || credencial(usuario) !== registro.credencial_hash) {
      await db.rollback();
      return res.status(400).json({ error: 'Link inválido ou expirado.' });
    }

    await db.execute(
      `UPDATE ${referencia.tabela_usuario} SET senha = ? WHERE id = ?`,
      [novaSenha, referencia.usuario_id]
    );

    await db.execute(
      `UPDATE recuperacao_senha SET utilizado_em = NOW()
       WHERE tabela_usuario = ? AND usuario_id = ?
       AND utilizado_em IS NULL`,
      [referencia.tabela_usuario, referencia.usuario_id]
    );

    await db.commit();

    return res.json({
      success: true,
      message: 'Senha redefinida com sucesso.'
    });
  } catch (error) {
    if (db) await db.rollback().catch(() => {});

    console.error('Erro na redefinição:', error.code || error.name);

    return res.status(500).json({
      error: 'Não foi possível redefinir a senha.'
    });
  } finally {
    if (db) db.release();
  }
};
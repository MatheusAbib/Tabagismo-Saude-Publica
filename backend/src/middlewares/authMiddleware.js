const jwt = require('jsonwebtoken');
const pool = require('../config/database');

module.exports = async (req, res, next) => {
  res.set('Cache-Control', 'no-store, private');

  const authHeader = req.headers.authorization;

  if (!authHeader) {
    return res.status(401).json({ message: 'Token não fornecido' });
  }

  const partes = authHeader.trim().split(/\s+/);

  if (partes.length !== 2 || !/^Bearer$/i.test(partes[0])) {
    return res.status(401).json({ message: 'Token mal formatado' });
  }

  let decoded;

  try {
    decoded = jwt.verify(partes[1], process.env.JWT_SECRET, {
      algorithms: ['HS256']
    });
  } catch (_) {
    return res.status(401).json({ message: 'Token inválido ou expirado' });
  }

  if (
    !decoded ||
    !Number.isSafeInteger(decoded.id) ||
    decoded.id <= 0 ||
    decoded.id > 2147483647 ||
    !Number.isSafeInteger(decoded.exp) ||
    typeof decoded.email !== 'string'
  ) {
    return res.status(401).json({ message: 'Identidade inválida' });
  }

  const tabela = decoded.table || 'usuarios';

  try {
    if (
      tabela === 'usuarios' &&
      ['comum', 'admin'].includes(decoded.tipo)
    ) {
      const [usuarios] = await pool.execute(
        'SELECT id, email, is_admin FROM usuarios WHERE id = ?',
        [decoded.id]
      );

      if (!usuarios.length) {
        return res.status(401).json({ message: 'Conta não encontrada' });
      }

      const usuario = usuarios[0];

      req.userId = usuario.id;
      req.userEmail = usuario.email;
      req.userTable = 'usuarios';
      req.userTipo = Number(usuario.is_admin) === 1 ? 'admin' : 'comum';

      return next();
    }

    if (
      tabela === 'enfermeiros' &&
      decoded.tipo === 'enfermeira'
    ) {
      const [enfermeiros] = await pool.execute(
        `SELECT e.id, e.email, e.upa_id
         FROM enfermeiros e
         INNER JOIN upas u ON u.id = e.upa_id
         WHERE e.id = ?
           AND e.tipo_usuario = 'enfermeira'`,
        [decoded.id]
      );

      if (!enfermeiros.length) {
        return res.status(401).json({ message: 'Conta profissional inválida' });
      }

      const enfermeira = enfermeiros[0];

      req.userId = enfermeira.id;
      req.userEmail = enfermeira.email;
      req.userTable = 'enfermeiros';
      req.userTipo = 'enfermeira';
      req.userUpaId = enfermeira.upa_id;

      return next();
    }

    return res.status(401).json({ message: 'Identidade inválida' });
  } catch (error) {
    console.error('Falha na autenticação:', error.code || error.name);

    return res.status(500).json({
      message: 'Não foi possível verificar a autenticação.'
    });
  }
};
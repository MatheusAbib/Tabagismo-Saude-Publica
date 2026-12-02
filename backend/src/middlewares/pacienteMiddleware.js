module.exports = (req, res, next) => {
  if (
    req.userTable !== 'usuarios' ||
    req.userTipo !== 'comum'
  ) {
    return res.status(403).json({
      error: 'Acesso exclusivo de pacientes.'
    });
  }

  return next();
};
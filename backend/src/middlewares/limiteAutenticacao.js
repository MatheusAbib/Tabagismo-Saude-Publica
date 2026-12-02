const crypto = require('crypto');

const registros = new Map();
const janela = 15 * 60 * 1000;

const limpeza = setInterval(() => {
  const agora = Date.now();

  for (const [chave, registro] of registros) {
    if (registro.expira <= agora) {
      registros.delete(chave);
    }
  }
}, 60000);

limpeza.unref();

function consumir(chave, maximo) {
  const agora = Date.now();
  let registro = registros.get(chave);

  if (!registro || registro.expira <= agora) {
    if (!registro && registros.size >= 20000) {
      return janela;
    }

    registro = {
      total: 0,
      expira: agora + janela
    };

    registros.set(chave, registro);
  }

  if (registro.total >= maximo) {
    return registro.expira - agora;
  }

  registro.total++;
  return 0;
}

function limitar(tipo, maximoIp, maximoConta) {
  return (req, res, next) => {
    const email = typeof req.body?.email === 'string'
      ? req.body.email.trim().toLowerCase().slice(0, 254)
      : '';

    const ip = req.ip || 'desconhecido';

    const esperaIp = consumir(`${tipo}:ip:${ip}`, maximoIp);

    if (esperaIp) {
      res.set('Retry-After', String(Math.ceil(esperaIp / 1000)));

      return res.status(429).json({
        error: 'Muitas tentativas. Tente novamente mais tarde.'
      });
    }

    if (email) {
      const hash = crypto
        .createHash('sha256')
        .update(email)
        .digest('hex');

      const esperaConta = consumir(
        `${tipo}:conta:${hash}`,
        maximoConta
      );

      if (esperaConta) {
        res.set('Retry-After', String(Math.ceil(esperaConta / 1000)));

        return res.status(429).json({
          error: 'Muitas tentativas. Tente novamente mais tarde.'
        });
      }
    }

    return next();
  };
}

module.exports = {
  login: limitar('login', 60, 10),
  cadastro: limitar('cadastro', 15, 5)
};
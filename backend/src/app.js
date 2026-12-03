require('dotenv').config();

const express = require('express');
const cors = require('cors');
const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const upaRoutes = require('./routes/upaRoutes');
const enrollmentRoutes = require('./routes/enrollmentRoutes');
const adminRoutes = require('./routes/adminRoutes');
const enfermeiraRoutes = require('./routes/enfermeiraRoutes');
const agendamentoPosTratamentoRoutes = require('./routes/agendamentoPosTratamentoRoutes');

const app = express();

app.disable('x-powered-by');

if (process.env.TRUST_PROXY_LOOPBACK === 'true') {
  app.set('trust proxy', 'loopback');
}

const origens = new Set([
  'https://desfumo.vercel.app',
  ...(process.env.CORS_ORIGINS || '')
    .split(',')
    .map(origem => origem.trim())
    .filter(Boolean)
]);

if (process.env.NODE_ENV !== 'production') {
  origens.add('http://localhost:8081');
  origens.add('http://127.0.0.1:8081');
}

app.use(cors({
  origin(origem, callback) {
    if (!origem || origens.has(origem)) {
      return callback(null, true);
    }

    const erro = new Error('Origem não autorizada.');
    erro.status = 403;

    return callback(erro);
  },
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  maxAge: 600
}));

app.use(express.json({ limit: '256kb' }));

app.use((req, res, next) => {
  res.set('X-Content-Type-Options', 'nosniff');
  res.set('Referrer-Policy', 'no-referrer');
  res.set('Cache-Control', 'no-store, private');
  next();
});

app.use('/api/auth', authRoutes);
app.use('/api/user', userRoutes);
app.use('/api/upa', upaRoutes);
app.use('/api/enrollment', enrollmentRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/enfermeira', enfermeiraRoutes);
app.use('/api/agendamentos-pos-tratamento', agendamentoPosTratamentoRoutes);

app.get('/', (req, res) => {
  res.json({ message: 'API Tabagismo App' });
});

app.use((req, res) => {
  res.status(404).json({ error: 'Recurso não encontrado.' });
});

app.use((error, req, res, next) => {
  if (res.headersSent) return next(error);

  const status = [400, 403, 413, 415].includes(error.status)
    ? error.status
    : 500;

  const mensagens = {
    400: 'Requisição inválida.',
    403: 'Acesso não autorizado.',
    413: 'Requisição muito extensa.',
    415: 'Formato não suportado.',
    500: 'Não foi possível processar a solicitação.'
  };

  if (status === 500) {
    console.error('Falha na API:', error.code || error.name);
  }

  return res.status(status).json({
    error: mensagens[status]
  });
});

module.exports = app;
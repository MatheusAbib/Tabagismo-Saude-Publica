require('dotenv').config();

if (!process.env.JWT_SECRET || Buffer.byteLength(process.env.JWT_SECRET, 'utf8') < 32) {
  throw new Error('JWT_SECRET ausente ou insuficiente.');
}

const app = require('./app');
const lembretePosTratamentoService = require('./services/lembretePosTratamentoService');
const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  lembretePosTratamentoService.iniciar();
  console.log(`API disponível na porta ${PORT}.`);
});
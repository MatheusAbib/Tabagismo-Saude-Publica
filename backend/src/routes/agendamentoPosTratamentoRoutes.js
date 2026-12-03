const express = require('express');
const authMiddleware = require('../middlewares/authMiddleware');
const pacienteMiddleware = require('../middlewares/pacienteMiddleware');
const protegerEAuditar = require('../middlewares/auditoriaMiddleware');
const controller = require('../controllers/agendamentoPosTratamentoController');

const router = express.Router();

router.use(authMiddleware);

router.get(
  '/paciente/:acompanhamentoId',
  pacienteMiddleware,
  controller.listar
);

router.post(
  '/paciente/:id/cancelar',
  pacienteMiddleware,
  controller.cancelar
);

router.get(
  '/paciente/:acompanhamentoId/solicitacoes',
  pacienteMiddleware,
  controller.listarSolicitacoesPaciente
);

router.post(
  '/paciente/:acompanhamentoId/solicitacoes',
  pacienteMiddleware,
  controller.criarSolicitacao
);

router.post(
  '/paciente/solicitacoes/:id/cancelar',
  pacienteMiddleware,
  controller.cancelarSolicitacao
);

const enfermeira = express.Router();

enfermeira.use(protegerEAuditar('enfermeira'));

enfermeira.get('/acompanhamentos/:acompanhamentoId/agendamentos', controller.listar);
enfermeira.post('/acompanhamentos/:acompanhamentoId/agendamentos', controller.criar);
enfermeira.post('/agendamentos/:id/reagendar', controller.reagendar);
enfermeira.post('/agendamentos/:id/cancelar', controller.cancelar);
enfermeira.post('/agendamentos/:id/falta', controller.registrarFalta);

enfermeira.get('/solicitacoes', controller.listarSolicitacoesEnfermeira);
enfermeira.post('/solicitacoes/:id/resolver', controller.resolverSolicitacao);

router.use('/enfermeira', enfermeira);

module.exports = router;
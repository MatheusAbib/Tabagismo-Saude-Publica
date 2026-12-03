const protegerEAuditar = require('../middlewares/auditoriaMiddleware');
const express = require('express');
const prontuarioController = require('../controllers/prontuarioController');
const acompanhamentoController = require('../controllers/acompanhamentoController');
const enfermeiraController = require('../controllers/enfermeiraController');
const enrollmentController = require('../controllers/enrollmentController');
const turmaController = require('../controllers/turmaController');
const authMiddleware = require('../middlewares/authMiddleware');

const router = express.Router();

router.use(authMiddleware);
router.use(protegerEAuditar('enfermeira'));
router.get('/me', enfermeiraController.getUserData);
router.get('/usuarios-espera', enfermeiraController.getUsuariosEmEspera);
router.put('/matricula-status', enfermeiraController.atualizarStatusMatricula);
router.get('/pacientes', enfermeiraController.getPacientesUnificados);
router.get('/usuarios', enfermeiraController.getUsuariosDaUPA);
router.get('/usuarios/:id', enfermeiraController.getUsuarioDetalhes);
router.get('/minha-upa', enfermeiraController.getMinhaUPA);
router.get('/contadores-usuarios', enfermeiraController.getContadoresUsuarios);
router.get('/dashboard-stats', enfermeiraController.getDashboardStats);

router.post('/presenca', enfermeiraController.registrarPresenca);
router.get('/presencas/:matriculaId', enfermeiraController.getPresencasPorMatricula);
router.get('/presencas', enfermeiraController.getPresencasDaUPA);
router.get('/presencas/estatisticas/:matriculaId', enfermeiraController.getEstatisticasPresenca);

router.get('/lista-presenca', enfermeiraController.getUsuariosMatriculadosComPresencas);
router.post('/presencas-lote', enfermeiraController.salvarPresencasEmLote);
router.get('/historico-presencas', enfermeiraController.getHistoricoPresencas);
router.get('/historico-usuarios', enfermeiraController.getHistoricoPorUsuario);
router.get('/historico-detalhado', enfermeiraController.getHistoricoDetalhado);

router.post('/encerrar-turma', enfermeiraController.encerrarTurma);

router.get('/turmas/:upaId', turmaController.getTurmasPorUPA);

router.get('/turmas-cronograma', enfermeiraController.getTurmasComCronograma);
router.get('/cronograma/:matriculaId', enrollmentController.getCronograma);
router.post('/cronograma', enfermeiraController.adicionarAulaCronograma);
router.delete('/cronograma/turma/:turmaId', enfermeiraController.deletarTodasAulasCronograma);
router.delete('/cronograma/:id', enfermeiraController.deletarAulaCronograma);

router.get('/turmas-concluidas', enfermeiraController.getTurmasConcluidas);
router.get('/turmas-concluidas/:id', enfermeiraController.getDetalhesTurmaConcluida);
router.put('/change-password', enfermeiraController.changePassword);

router.get('/acompanhamentos', acompanhamentoController.listar);
router.get('/acompanhamentos/contadores', acompanhamentoController.contadores);
router.post('/acompanhamentos/:id/encerrar', acompanhamentoController.encerrar);

router.get('/prontuario/registro/:id', prontuarioController.detalhar);
router.get('/prontuario/:usuarioId', prontuarioController.listar);
router.post('/prontuario', prontuarioController.criar);
router.post('/prontuario/:id/correcao', prontuarioController.corrigir);

module.exports = router;

const prontuarioController = require('../controllers/prontuarioController');
const express = require('express');
const userController = require('../controllers/userController');
const sintomaController = require('../controllers/sintomaController');
const authMiddleware = require('../middlewares/authMiddleware');
const notificacaoController = require('../controllers/notificacaoController');

const pacienteMiddleware = require('../middlewares/pacienteMiddleware');

const router = express.Router();

router.use(authMiddleware);

router.get('/prontuario', pacienteMiddleware, prontuarioController.listarMeuProntuario);

router.get('/me', authMiddleware, userController.getUserData);
router.put('/update', userController.updateUser);
router.put('/change-password', userController.changePassword);
router.put('/goal', pacienteMiddleware, userController.updateGoal);
router.post('/sintomas', pacienteMiddleware, sintomaController.registrarSintoma);
router.get('/sintomas', pacienteMiddleware, sintomaController.getSintomasUsuario);
router.get('/sintomas/hoje', pacienteMiddleware, sintomaController.getSintomaHoje);

router.get('/notificacoes', pacienteMiddleware, notificacaoController.getNotificacoes);
router.put('/notificacoes/:id/lida', pacienteMiddleware, notificacaoController.marcarComoLida);
router.put('/notificacoes/lidas/todas', pacienteMiddleware, notificacaoController.marcarTodasComoLidas);
router.delete('/notificacoes/limpar', pacienteMiddleware, notificacaoController.limparTodasNotificacoes);

module.exports = router;
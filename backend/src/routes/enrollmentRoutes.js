const express = require('express');
const enrollmentController = require('../controllers/enrollmentController');
const authMiddleware = require('../middlewares/authMiddleware');

const pacienteMiddleware = require('../middlewares/pacienteMiddleware');

const router = express.Router();

router.use(authMiddleware);
router.post('/create', pacienteMiddleware, enrollmentController.createEnrollment);
router.get('/my-enrollments', pacienteMiddleware, enrollmentController.getUserEnrollments);
router.put('/:enrollmentId/status', enrollmentController.updateEnrollmentStatus);
router.put('/:enrollmentId/dados', pacienteMiddleware, enrollmentController.updateEnrollmentData);
router.delete('/:enrollmentId/cancel', pacienteMiddleware, enrollmentController.cancelEnrollment);

router.get('/minhas-presencas', pacienteMiddleware, enrollmentController.getMinhasPresencas);
router.get('/minhas-presencas/:matriculaId', pacienteMiddleware, enrollmentController.getMinhasPresencasPorMatricula);

router.get('/cronograma/:matriculaId', pacienteMiddleware, enrollmentController.getCronograma);
router.get('/verificar-ativa', pacienteMiddleware, enrollmentController.verificarMatriculaAtiva);

module.exports = router;

const turmaController = require('../controllers/turmaController');
const express = require('express');
const upaController = require('../controllers/upaController');
const authMiddleware = require('../middlewares/authMiddleware');

const router = express.Router();

router.use(authMiddleware);
router.get('/search', upaController.searchUPA);
router.get('/upa/:id', authMiddleware, upaController.getUPAById);

router.get('/turmas/:upaId', turmaController.getTurmasDisponiveis);

module.exports = router;

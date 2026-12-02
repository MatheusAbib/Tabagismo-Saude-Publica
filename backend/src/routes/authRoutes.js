const express = require('express');
const authController = require('../controllers/authController');
const recuperacaoSenha = require('../controllers/recuperacaoSenhaController');

const limite = require('../middlewares/limiteAutenticacao');

const router = express.Router();

router.post('/register', limite.cadastro, authController.register);
router.post('/login', limite.login, authController.login);
router.post('/forgot-password', recuperacaoSenha.solicitar);
router.post('/validate-reset-token', recuperacaoSenha.validar);
router.post('/reset-password', recuperacaoSenha.redefinir);

module.exports = router;
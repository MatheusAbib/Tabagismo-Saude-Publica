const notificacaoController = require('./notificacaoController');
// backend/src/controllers/authController.js
const User = require('../models/User');
const Enfermeiro = require('../models/Enfermeiro');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

exports.register = async (req, res) => {
  try {
    console.log('Solicitação de cadastro recebida.');
    const { email, cpf, telefone } = req.body;
    
    const existingUser = await User.findByEmail(email);
    if (existingUser) {
      return res.status(400).json({ error: 'Email já cadastrado' });
    }
    
    if (cpf) {
      const existingCpf = await User.findByCpf(cpf);
      if (existingCpf) {
        return res.status(400).json({ error: 'CPF já cadastrado' });
      }
    }
    
    const userId = await User.create(req.body);
    
    res.status(201).json({ 
      message: 'Usuário cadastrado com sucesso',
      userId 
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Erro ao cadastrar usuário' });
  }
};


exports.login = async (req, res) => {
  try {
    const { email, senha } = req.body;
    
    let user = await User.findByEmail(email);
    let tipo = 'comum';
    
    if (!user) {
      user = await Enfermeiro.findByEmail(email);
      tipo = 'enfermeira';
    }
    
    if (!user) {
      return res.status(401).json({ message: 'Email ou senha inválidos' });
    }
    
    const validPassword = await bcrypt.compare(senha, user.senha);
    if (!validPassword) {
      return res.status(401).json({ message: 'Email ou senha inválidos' });
    }
    
const token = jwt.sign(
  { id: user.id, email: user.email, tipo: tipo, table: tipo === 'enfermeira' ? 'enfermeiros' : 'usuarios' },
  process.env.JWT_SECRET,
  { expiresIn: '7d' }
);
    
    let userData;
    
    if (tipo === 'enfermeira') {
      userData = {
        id: user.id,
        nomeCompleto: user.nome_completo,
        email: user.email,
        telefone: user.telefone,
        tipo_usuario: user.tipo_usuario || 'enfermeira',
        upa_id: user.upa_id,
        upa_nome: user.upa_nome,
      };
    } else {
      userData = {
        id: user.id,
        nomeCompleto: user.nome_completo,
        sexo: user.sexo,
        dataNascimento: user.data_nascimento,
        idade: user.idade,
        email: user.email,
        cpf: user.cpf,
        telefone: user.telefone,
        score_fagestrom: user.score_fagestrom,
        dataFagerstrom: user.data_fagerstrom ?? null,
        stop_date: user.stop_date,
        target_days: user.target_days,
        cigarros_por_dia: user.cigarros_por_dia,
        valor_carteira: user.valor_carteira,
        is_admin: user.is_admin || 0,
        tipo_usuario: user.tipo_usuario || 'comum',
        upa_id: user.upa_id,
        upa_nome: user.upa_nome,
      };
    }
    if (tipo === 'comum') {
      await notificacaoController.criarNotificacao(
        user.id,
        'Login realizado',
        'Você acessou sua conta com sucesso.',
        'sucesso',
        null
      );
    }

    
    res.json({ 
      message: 'Login realizado com sucesso',
      token,
      user: userData,
      tipo: tipo
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: 'Erro ao fazer login' });
  }
};
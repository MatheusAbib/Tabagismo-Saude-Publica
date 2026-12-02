const notificacaoController = require('./notificacaoController');
// backend/src/controllers/authController.js
const User = require('../models/User');
const Enfermeiro = require('../models/Enfermeiro');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

function emailValido(email) {
  return typeof email === 'string' &&
    email.length <= 254 &&
    /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function senhaValida(senha) {
  return typeof senha === 'string' &&
    senha.length >= 6 &&
    Buffer.byteLength(senha, 'utf8') <= 72 &&
    /[A-Z]/.test(senha) &&
    /[a-z]/.test(senha) &&
    /[0-9]/.test(senha) &&
    /[^A-Za-z0-9\s]/.test(senha);
}

function cpfValido(cpf) {
  if (!/^\d{11}$/.test(cpf) || /^(\d)\1{10}$/.test(cpf)) {
    return false;
  }

  for (let tamanho = 9; tamanho <= 10; tamanho++) {
    let soma = 0;

    for (let i = 0; i < tamanho; i++) {
      soma += Number(cpf[i]) * (tamanho + 1 - i);
    }

    const resto = (soma * 10) % 11;
    const digito = resto === 10 ? 0 : resto;

    if (digito !== Number(cpf[tamanho])) return false;
  }

  return true;
}

exports.register = async (req, res) => {
  try {
    const dados = req.body || {};

    const nomeCompleto = typeof dados.nomeCompleto === 'string'
      ? dados.nomeCompleto.trim()
      : '';

    const email = typeof dados.email === 'string'
      ? dados.email.trim().toLowerCase()
      : '';

    const cpf = typeof dados.cpf === 'string'
      ? dados.cpf.replace(/\D/g, '')
      : '';

    const telefone = typeof dados.telefone === 'string'
      ? dados.telefone.replace(/\D/g, '')
      : '';

    const sexo = typeof dados.sexo === 'string'
      ? dados.sexo.trim()
      : '';

    const senha = dados.senha;

    if (
      nomeCompleto.length < 3 ||
      nomeCompleto.length > 150 ||
      !emailValido(email) ||
      !cpfValido(cpf) ||
      !senhaValida(senha) ||
      (telefone && telefone.length !== 11) ||
      sexo.length > 30
    ) {
      return res.status(400).json({
        error: 'Confira os dados informados no cadastro.'
      });
    }

    let dataNascimento = null;
    let idade = null;

    if (dados.dataNascimento) {
      if (
        typeof dados.dataNascimento !== 'string' ||
        !/^\d{4}-\d{2}-\d{2}(?:T.*)?$/.test(dados.dataNascimento)
      ) {
        return res.status(400).json({
          error: 'Data de nascimento inválida.'
        });
      }

      dataNascimento = dados.dataNascimento.split('T')[0];

      const [ano, mes, dia] = dataNascimento.split('-').map(Number);
      const nascimento = new Date(ano, mes - 1, dia);
      const hoje = new Date();

      if (
        ano < 1900 ||
        nascimento.getFullYear() !== ano ||
        nascimento.getMonth() !== mes - 1 ||
        nascimento.getDate() !== dia ||
        nascimento > hoje
      ) {
        return res.status(400).json({
          error: 'Data de nascimento inválida.'
        });
      }

      idade = hoje.getFullYear() - ano;

      if (
        hoje.getMonth() < mes - 1 ||
        (hoje.getMonth() === mes - 1 && hoje.getDate() < dia)
      ) {
        idade--;
      }
    }

    const existente = await User.findByEmail(email);
    const profissional = await Enfermeiro.findByEmail(email);

    if (existente || profissional) {
      return res.status(400).json({
        error: 'Email já cadastrado'
      });
    }

    if (await User.findByCpf(cpf)) {
      return res.status(400).json({
        error: 'CPF já cadastrado'
      });
    }

    const userId = await User.create({
      nomeCompleto,
      sexo: sexo || null,
      dataNascimento,
      idade,
      email,
      senha,
      cpf,
      telefone: telefone || null
    });

    return res.status(201).json({
      message: 'Usuário cadastrado com sucesso',
      userId
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        error: 'Dados já cadastrados.'
      });
    }

    console.error('Falha no cadastro:', error.code || error.name);

    return res.status(500).json({
      message: 'Erro ao cadastrar usuário'
    });
  }
};

exports.login = async (req, res) => {
  try {
    const email = typeof req.body?.email === 'string'
      ? req.body.email.trim().toLowerCase()
      : '';

    const senha = req.body?.senha;

    if (
      !emailValido(email) ||
      typeof senha !== 'string' ||
      !senha.length ||
      Buffer.byteLength(senha, 'utf8') > 72
    ) {
      return res.status(401).json({
        message: 'Email ou senha inválidos'
      });
    }
    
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
  { expiresIn: '7d', algorithm: 'HS256' }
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
    console.error('Falha no login:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao fazer login' });
  }
};
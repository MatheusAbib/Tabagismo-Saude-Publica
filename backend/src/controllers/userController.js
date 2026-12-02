const pool = require('../config/database');
const User = require('../models/User');
const notificacaoController = require('./notificacaoController');
const bcrypt = require('bcryptjs');

exports.getUserData = async (req, res) => {
  try {
    const userId = req.userId;
    const userTable = req.userTable || 'usuarios';
    
    let user;
    
    if (userTable === 'enfermeiros') {
      const [rows] = await pool.execute(
        'SELECT id, nome_completo, email, telefone, cpf, upa_id, tipo_usuario, created_at FROM enfermeiros WHERE id = ?',
        [userId]
      );
      user = rows[0];
      
      if (!user) {
        return res.status(404).json({ message: 'Enfermeira não encontrada' });
      }
      
      return res.json({ 
        success: true,
        user: {
          id: user.id,
          nomeCompleto: user.nome_completo || '',
          sexo: '',
          dataNascimento: null,
          idade: null,
          email: user.email || '',
          cpf: user.cpf || '',
          telefone: user.telefone || '',
          scoreFagestrom: null,
          stop_date: null,
          target_days: null,
          cigarros_por_dia: null,
          valor_carteira: null,
          is_admin: 0,
          tipo_usuario: user.tipo_usuario || 'enfermeira',
          upa_id: user.upa_id || null,
        }
      });
    }
    
    user = await User.findById(userId);
    
    if (!user) {
      return res.status(404).json({ message: 'Usuário não encontrado' });
    }
    
    let stopDateFormatted = null;
    if (user.stop_date) {
      const dateStr = new Date(user.stop_date).toISOString().split('T')[0];
      stopDateFormatted = dateStr;
    }
    
    res.json({ 
      success: true,
      user: {
        id: user.id,
        nomeCompleto: user.nome_completo || '',
        sexo: user.sexo || '',
        dataNascimento: user.data_nascimento || null,
        idade: user.idade || 0,
        email: user.email || '',
        cpf: user.cpf || '',
        telefone: user.telefone || '',
        scoreFagestrom: user.score_fagestrom ?? null,
        dataFagerstrom: user.data_fagerstrom ?? null,
        stop_date: stopDateFormatted,
        target_days: user.target_days || null,
        cigarros_por_dia: user.cigarros_por_dia || null,
        valor_carteira: user.valor_carteira || null,
        is_admin: user.is_admin || 0,
        tipo_usuario: user.tipo_usuario || 'comum',
        upa_id: user.upa_id || null,
      }
    });
  } catch (error) {
    console.error('Erro em getUserData:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao buscar dados do usuário: ' });
  }
};

exports.updateUser = async (req, res) => {
  try {
    const userId = req.userId;
    const userTable = req.userTable || 'usuarios';
    const { nomeCompleto, sexo, email, telefone, scoreFagestrom, dataNascimento } = req.body;
    
    let updated;
    
    if (userTable === 'enfermeiros') {
      const [result] = await pool.execute(
        'UPDATE enfermeiros SET nome_completo = ?, email = ?, telefone = ? WHERE id = ?',
        [nomeCompleto, email, telefone, userId]
      );
      updated = result.affectedRows;
    } else {
      if (scoreFagestrom !== undefined && scoreFagestrom !== null) {
        if (req.userTipo !== 'comum') {
          return res.status(403).json({
            error: 'Acesso exclusivo de pacientes.'
          });
        }

        if (
          !Number.isInteger(scoreFagestrom) ||
          scoreFagestrom < 0 ||
          scoreFagestrom > 10
        ) {
          return res.status(400).json({
            error: 'Pontuação de Fagerström inválida.'
          });
        }
        const [result] = await pool.execute(
          'UPDATE usuarios SET score_fagestrom = ?, data_fagerstrom = NOW() WHERE id = ?',
          [scoreFagestrom, userId]
        );
        updated = result.affectedRows;
      
        if (updated > 0) {
          await notificacaoController.criarNotificacao(
            userId,
            'Teste de Fagerström salvo',
            'O resultado do seu teste foi salvo com sucesso.',
            'fagerstrom',
            null
          );
        }
      } else {
        const [usuarios] = await pool.execute(
          'SELECT data_nascimento, idade, is_admin FROM usuarios WHERE id = ?',
          [userId]
        );

        if (usuarios.length === 0) {
          return res.status(404).json({ message: 'Usuário não encontrado' });
        }

        const usuario = usuarios[0];
        let nascimento = usuario.data_nascimento;
        let idadeCalculada = usuario.idade;

        if (dataNascimento !== undefined) {
          if (
            typeof dataNascimento !== 'string' ||
            !/^\d{4}-\d{2}-\d{2}$/.test(dataNascimento)
          ) {
            return res.status(400).json({
              message: 'Informe uma data de nascimento válida'
            });
          }

          const [ano, mes, dia] = dataNascimento.split('-').map(Number);
          const data = new Date(ano, mes - 1, dia);
          const hoje = new Date();

          if (
            ano < 1900 ||
            data.getFullYear() !== ano ||
            data.getMonth() !== mes - 1 ||
            data.getDate() !== dia ||
            data > hoje
          ) {
            return res.status(400).json({
              message: 'Informe uma data de nascimento válida'
            });
          }

          idadeCalculada = hoje.getFullYear() - ano;

          if (
            hoje.getMonth() < mes - 1 ||
            (hoje.getMonth() === mes - 1 && hoje.getDate() < dia)
          ) {
            idadeCalculada--;
          }

          nascimento = dataNascimento;
        }

        const telefoneLimpo = String(telefone ?? '').replace(/\D/g, '');
        const sexoInformado = String(sexo ?? '').trim();

        if (!usuario.is_admin && dataNascimento !== undefined) {
          if (!sexoInformado || telefoneLimpo.length !== 11) {
            return res.status(400).json({
              message: 'Preencha o sexo e um telefone válido'
            });
          }
        }

        const [result] = await pool.execute(
          'UPDATE usuarios SET nome_completo = ?, sexo = ?, email = ?, telefone = ?, data_nascimento = ?, idade = ? WHERE id = ?',
          [
            nomeCompleto,
            sexoInformado || null,
            email,
            telefoneLimpo || null,
            nascimento,
            idadeCalculada,
            userId
          ]
        );
        updated = result.affectedRows;
      }
    }
    
    if (updated === 0) {
      return res.status(404).json({ message: 'Usuário não encontrado' });
    }
    
    res.json({ 
      success: true,
      message: 'Dados atualizados com sucesso' 
    });
  } catch (error) {
    console.error('Erro no updateUser:', error.code || error.name);
    res.status(500).json({ message: 'Erro ao atualizar dados: ' });
  }
};

exports.changePassword = async (req, res) => {
  try {
    const userId = req.userId;
    const userTable = req.userTable || 'usuarios';
    const { currentPassword, newPassword } = req.body || {};

    if (
      typeof currentPassword !== 'string' ||
      !currentPassword.length ||
      Buffer.byteLength(currentPassword, 'utf8') > 72 ||
      typeof newPassword !== 'string' ||
      newPassword.length < 6 ||
      Buffer.byteLength(newPassword, 'utf8') > 72 ||
      !/[A-Z]/.test(newPassword) ||
      !/[a-z]/.test(newPassword) ||
      !/[0-9]/.test(newPassword) ||
      !/[^A-Za-z0-9\s]/.test(newPassword)
    ) {
      return res.status(400).json({
        error: 'Informe uma senha válida com maiúscula, minúscula, número e caractere especial.'
      });
    }
    
    const bcrypt = require('bcryptjs');
    const pool = require('../config/database');
    
    let users;
    
    if (userTable === 'enfermeiros') {
      [users] = await pool.query('SELECT * FROM enfermeiros WHERE id = ?', [userId]);
    } else {
      [users] = await pool.query('SELECT * FROM usuarios WHERE id = ?', [userId]);
    }
    
    if (users.length === 0) {
      return res.status(404).json({ error: 'Usuário não encontrado' });
    }
    
    const user = users[0];
    
    const isValid = await bcrypt.compare(currentPassword, user.senha);
    if (!isValid) {
      return res.status(401).json({ error: 'Senha atual incorreta' });
    }
    
    const hashedPassword = await bcrypt.hash(newPassword, 10);
    
    if (userTable === 'enfermeiros') {
      await pool.query('UPDATE enfermeiros SET senha = ? WHERE id = ?', [hashedPassword, userId]);
    } else {
      await pool.query('UPDATE usuarios SET senha = ? WHERE id = ?', [hashedPassword, userId]);
    }
    
    res.json({ message: 'Senha alterada com sucesso' });
  } catch (error) {
    console.error('Erro ao alterar senha:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};
exports.updateGoal = async (req, res) => {
  const userId = req.userId;
  let { stopDate, targetDays, cigarrosPorDia, valorCarteira } = req.body;
  
  try {
    if (stopDate) {
      stopDate = stopDate.split('T')[0];
    }
    
    const query = 'UPDATE usuarios SET stop_date = ?, target_days = ?, cigarros_por_dia = ?, valor_carteira = ? WHERE id = ?';
    await pool.execute(query, [stopDate, targetDays, cigarrosPorDia, valorCarteira, userId]);

    await notificacaoController.criarNotificacao(
      userId,
      'Meta salva',
      'Sua meta de acompanhamento foi salva com sucesso.',
      'sucesso',
      null
    );
    res.json({ message: 'Meta atualizada com sucesso' });
  } catch (error) {
    console.error('Erro em updateGoal:', error.code || error.name);
    res.status(500).json({ error: 'Não foi possível processar a solicitação.' });
  }
};
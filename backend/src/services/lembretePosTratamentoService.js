const pool = require('../config/database');

let executando = false;
let iniciado = false;

const obterAmanha = () => {
  const partes = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'America/Sao_Paulo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit'
  }).formatToParts(new Date());

  const obter = tipo => Number(partes.find(p => p.type === tipo).value);

  return new Date(Date.UTC(
    obter('year'),
    obter('month') - 1,
    obter('day') + 1
  )).toISOString().slice(0, 10);
};

const enviarLembretes = async () => {
  if (executando) return;

  executando = true;

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const amanha = obterAmanha();

    const [agendamentos] = await connection.execute(
      `SELECT g.id, a.usuario_id,
              TIME_FORMAT(g.horario, '%H:%i') AS horario,
              u.nome AS upa_nome
       FROM agendamentos_pos_tratamento g
       INNER JOIN acompanhamentos a ON a.id = g.acompanhamento_id
       INNER JOIN upas u ON u.id = a.upa_id
       WHERE g.status = 'agendado'
         AND g.data_agendamento = ?
         AND g.lembrete_enviado_em IS NULL
         AND a.status = 'pos_tratamento'
         AND a.data_encerramento IS NULL
       ORDER BY g.id
       LIMIT 100
       FOR UPDATE`,
      [amanha]
    );

    for (const agendamento of agendamentos) {
      await connection.execute(
        `INSERT INTO notificacoes
         (usuario_id, titulo, mensagem, tipo, acao_url)
         VALUES (?, ?, ?, ?, ?)`,
        [
          agendamento.usuario_id,
          'Lembrete de atendimento',
          `Você possui um retorno presencial amanhã, às ${agendamento.horario}, na unidade ${agendamento.upa_nome}.`,
          'info',
          null
        ]
      );

      await connection.execute(
        `UPDATE agendamentos_pos_tratamento
         SET lembrete_enviado_em = NOW(),
             updated_at = NOW()
         WHERE id = ?`,
        [agendamento.id]
      );
    }

    await connection.commit();

    if (agendamentos.length) {
      console.log(`Lembretes de pós-tratamento enviados: ${agendamentos.length}`);
    }
  } catch (error) {
    if (connection) {
      await connection.rollback().catch(() => {});
    }

    console.error('Erro nos lembretes de pós-tratamento:', error.code || error.name);
  } finally {
    if (connection) connection.release();

    executando = false;
  }
};

const iniciar = () => {
  if (iniciado) return;

  iniciado = true;

  enviarLembretes();

  setInterval(enviarLembretes, 5 * 60 * 1000).unref();
};

module.exports = {
  iniciar,
  enviarLembretes
};
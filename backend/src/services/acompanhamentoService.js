const recuperarDataInicio = async (connection, matriculaId) => {
  const [registros] = await connection.execute(
    `SELECT DATE_FORMAT(MIN(data_registro), '%Y-%m-%d') AS data_inicio
     FROM (
       SELECT data AS data_registro
       FROM presencas
       WHERE matricula_id = ?

       UNION ALL

       SELECT data_atendimento AS data_registro
       FROM prontuario_registros
       WHERE matricula_id = ?
     ) registros`,
    [matriculaId, matriculaId]
  );

  const data = registros[0]?.data_inicio || null;

  return {
    data,
    origem: data ? 'primeiro_registro' : 'desconhecida'
  };
};

const iniciar = async (connection, matriculaId, novaConfirmacao = false) => {
  const [matriculas] = await connection.execute(
    `SELECT id, usuario_id, upa_id, status
     FROM matriculas
     WHERE id = ?
     FOR UPDATE`,
    [matriculaId]
  );

  const matricula = matriculas[0];

  if (!matricula || matricula.status !== 'matriculado') {
    throw new Error('Matrícula ativa não encontrada.');
  }

  const [existentes] = await connection.execute(
    `SELECT id, status
     FROM acompanhamentos
     WHERE matricula_id = ?
     FOR UPDATE`,
    [matriculaId]
  );

  if (existentes.length) {
    if (existentes[0].status !== 'em_tratamento') {
      throw new Error('Esta matrícula já possui acompanhamento finalizado ou em outra etapa.');
    }

    return existentes[0].id;
  }

  const referencia = novaConfirmacao
    ? { data: null, origem: 'confirmacao_matricula' }
    : await recuperarDataInicio(connection, matricula.id);

  const [resultado] = await connection.execute(
    `INSERT INTO acompanhamentos
     (usuario_id, upa_id, matricula_id, status,
      data_inicio, origem_data_inicio)
     VALUES (?, ?, ?, 'em_tratamento', IF(? = 'confirmacao_matricula', CURDATE(), ?), ?)`,
    [
      matricula.usuario_id,
      matricula.upa_id,
      matricula.id,
      referencia.origem,
      referencia.data,
      referencia.origem
    ]
  );

  return resultado.insertId;
};

const iniciarPosTratamento = async (
  connection,
  matriculaId,
  turmaConcluidaId
) => {
  const acompanhamentoId = await iniciar(connection, matriculaId);

  const [resultado] = await connection.execute(
    `UPDATE acompanhamentos
     SET status = 'pos_tratamento',
         turma_concluida_id = ?,
         data_inicio_pos_tratamento = CURDATE(),
         updated_at = NOW()
     WHERE id = ?
       AND status = 'em_tratamento'`,
    [turmaConcluidaId, acompanhamentoId]
  );

  if (resultado.affectedRows !== 1) {
    throw new Error('Não foi possível iniciar o pós-tratamento.');
  }

  return acompanhamentoId;
};

const finalizar = async (
  connection,
  acompanhamentoId,
  upaId,
  enfermeiroId,
  status,
  motivo
) => {
  if (!['encerrado', 'interrompido'].includes(status)) {
    throw new Error('Situação de encerramento inválida.');
  }

  if (typeof motivo !== 'string' || !motivo.trim()) {
    throw new Error('Informe a justificativa do encerramento.');
  }

  const [resultado] = await connection.execute(
    `UPDATE acompanhamentos
     SET status = ?,
         data_encerramento = CURDATE(),
         enfermeiro_encerramento_id = ?,
         motivo_encerramento = ?,
         updated_at = NOW()
     WHERE id = ?
       AND upa_id = ?
       AND status = 'pos_tratamento'`,
    [status, enfermeiroId, motivo.trim(), acompanhamentoId, upaId]
  );

  if (resultado.affectedRows !== 1) {
    throw new Error('Acompanhamento indisponível para encerramento.');
  }

  return acompanhamentoId;
};

const iniciarCancelamento = async (connection, matricula) => {
  const [existentes] = await connection.execute(
    `SELECT id, status FROM acompanhamentos
     WHERE matricula_id = ? FOR UPDATE`,
    [matricula.id]
  );

  if (existentes.length) {
    if (existentes[0].status !== 'em_tratamento') {
      throw new Error('Acompanhamento indisponível para cancelamento.');
    }

    return existentes[0].id;
  }

  const referencia = await recuperarDataInicio(connection, matricula.id);

  const [resultado] = await connection.execute(
    `INSERT INTO acompanhamentos
     (usuario_id, upa_id, matricula_id, status,
      data_inicio, origem_data_inicio)
     VALUES (?, ?, ?, 'em_tratamento', ?, ?)`,
    [
      matricula.usuario_id,
      matricula.upa_id,
      matricula.id,
      referencia.data,
      referencia.origem
    ]
  );

  return resultado.insertId;
};

module.exports = {
  iniciarCancelamento,
  iniciar,
  iniciarPosTratamento,
  finalizar
};
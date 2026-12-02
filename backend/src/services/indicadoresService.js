const pool = require('../config/database');

async function obterIndicadores(upaId = null) {
  const params = upaId === null ? [] : [upaId];
  const filtroA = upaId === null ? '' : 'WHERE a.upa_id = ?';
  const filtroP = upaId === null ? '' : 'AND p.upa_id = ?';

  const [acompanhamentos] = await pool.execute(
    `SELECT
       COUNT(*) AS total,
       COUNT(DISTINCT a.usuario_id) AS pacientes,
       COUNT(CASE
         WHEN a.status = 'em_tratamento'
           AND a.data_encerramento IS NULL THEN 1
       END) AS em_tratamento,
       COUNT(CASE
         WHEN a.status = 'pos_tratamento'
           AND a.data_encerramento IS NULL THEN 1
       END) AS pos_tratamento,
       COUNT(CASE
         WHEN a.status = 'encerrado' THEN 1
       END) AS encerrados,
       COUNT(CASE
         WHEN a.status = 'interrompido' THEN 1
       END) AS interrompidos
     FROM acompanhamentos a
     ${filtroA}`,
    params
  );

  const [atendimentos] = await pool.execute(
    `SELECT
       COUNT(*) AS total,
       COUNT(DISTINCT p.usuario_id) AS pacientes_atendidos,
       COUNT(CASE
         WHEN p.tipo_atendimento = 'pos_tratamento' THEN 1
       END) AS pos_tratamento,
       COUNT(CASE
         WHEN p.acompanhamento_id IS NULL THEN 1
       END) AS sem_vinculo
     FROM prontuario_registros p
     WHERE NOT EXISTS (
       SELECT 1
       FROM prontuario_registros c
       WHERE c.registro_anterior_id = p.id
     )
     ${filtroP}`,
    params
  );

  const [mensal] = await pool.execute(
    `SELECT
       DATE_FORMAT(p.data_atendimento, '%Y-%m') AS mes,
       COUNT(*) AS total,
       COUNT(CASE
         WHEN p.tipo_atendimento = 'pos_tratamento' THEN 1
       END) AS pos_tratamento
     FROM prontuario_registros p
     WHERE p.data_atendimento >= DATE_SUB(
       DATE_FORMAT(CURDATE(), '%Y-%m-01'),
       INTERVAL 11 MONTH
     )
     AND p.data_atendimento <= CURDATE()
     AND NOT EXISTS (
       SELECT 1
       FROM prontuario_registros c
       WHERE c.registro_anterior_id = p.id
     )
     ${filtroP}
     GROUP BY DATE_FORMAT(p.data_atendimento, '%Y-%m')
     ORDER BY mes ASC`,
    params
  );

  const numerico = registro => Object.fromEntries(
    Object.entries(registro).map(
      ([chave, valor]) => [chave, Number(valor || 0)]
    )
  );

  return {
    acompanhamentos: numerico(acompanhamentos[0]),
    atendimentos: numerico(atendimentos[0]),
    atendimentos_mensais: mensal.map(item => ({
      mes: item.mes,
      total: Number(item.total),
      pos_tratamento: Number(item.pos_tratamento)
    }))
  };
}

module.exports = { obterIndicadores };
const pool = require('../config/database');

async function obterComparativoUPAs() {
  const [unidades] = await pool.execute(
    `SELECT
       u.id AS upa_id,
       u.nome AS upa_nome,
       COALESCE(a.pacientes, 0) AS pacientes,
       COALESCE(a.em_tratamento, 0) AS em_tratamento,
       COALESCE(a.pos_tratamento, 0) AS pos_tratamento,
       COALESCE(a.encerrados, 0) AS encerrados,
       COALESCE(a.interrompidos, 0) AS interrompidos,
       COALESCE(p.atendimentos, 0) AS atendimentos,
       COALESCE(c.sem_fumar, 0) AS sem_fumar,
       COALESCE(c.com_informacao, 0) AS com_informacao
     FROM upas u
     LEFT JOIN (
       SELECT
         upa_id,
         COUNT(DISTINCT usuario_id) AS pacientes,
         COUNT(CASE
           WHEN status = 'em_tratamento'
             AND data_encerramento IS NULL THEN 1
         END) AS em_tratamento,
         COUNT(CASE
           WHEN status = 'pos_tratamento'
             AND data_encerramento IS NULL THEN 1
         END) AS pos_tratamento,
         COUNT(CASE
           WHEN status = 'encerrado' THEN 1
         END) AS encerrados,
         COUNT(CASE
           WHEN status = 'interrompido' THEN 1
         END) AS interrompidos
       FROM acompanhamentos
       GROUP BY upa_id
     ) a ON a.upa_id = u.id
     LEFT JOIN (
       SELECT
         p.upa_id,
         COUNT(*) AS atendimentos
       FROM prontuario_registros p
       WHERE NOT EXISTS (
         SELECT 1
         FROM prontuario_registros correcao
         WHERE correcao.registro_anterior_id = p.id
       )
       GROUP BY p.upa_id
     ) p ON p.upa_id = u.id
     LEFT JOIN (
       SELECT
         a.upa_id,
         COUNT(CASE
           WHEN r.situacao_tabagismo = 'sem_fumar' THEN 1
         END) AS sem_fumar,
         COUNT(CASE
           WHEN r.situacao_tabagismo IN (
             'fumando',
             'reduzindo',
             'sem_fumar',
             'recaida'
           ) THEN 1
         END) AS com_informacao
       FROM acompanhamentos a
       LEFT JOIN prontuario_registros r
         ON r.id = (
           SELECT ultimo.id
           FROM prontuario_registros ultimo
           WHERE ultimo.acompanhamento_id = a.id
             AND ultimo.usuario_id = a.usuario_id
             AND ultimo.upa_id = a.upa_id
             AND NOT EXISTS (
               SELECT 1
               FROM prontuario_registros correcao
               WHERE correcao.registro_anterior_id = ultimo.id
             )
           ORDER BY ultimo.data_atendimento DESC, ultimo.id DESC
           LIMIT 1
         )
       GROUP BY a.upa_id
     ) c ON c.upa_id = u.id
     ORDER BY u.nome ASC, u.id ASC`
  );

  return unidades.map(item => {
    const semFumar = Number(item.sem_fumar);
    const comInformacao = Number(item.com_informacao);

    return {
      upa_id: Number(item.upa_id),
      upa_nome: item.upa_nome,
      pacientes: Number(item.pacientes),
      em_tratamento: Number(item.em_tratamento),
      pos_tratamento: Number(item.pos_tratamento),
      encerrados: Number(item.encerrados),
      interrompidos: Number(item.interrompidos),
      atendimentos: Number(item.atendimentos),
      sem_fumar: semFumar,
      com_informacao: comInformacao,
      percentual_sem_fumar: comInformacao > 0
        ? Number((semFumar / comInformacao * 100).toFixed(1))
        : null
    };
  });
}

module.exports = { obterComparativoUPAs };
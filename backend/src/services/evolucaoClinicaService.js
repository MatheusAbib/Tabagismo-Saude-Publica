const pool = require('../config/database');

const categorias = [
  'fumando',
  'reduzindo',
  'sem_fumar',
  'recaida',
  'nao_informado'
];

function resumir(registros) {
  const resultado = {
    total: registros.length,
    fumando: 0,
    reduzindo: 0,
    sem_fumar: 0,
    recaida: 0,
    nao_informado: 0,
    sem_registro: 0
  };

  for (const registro of registros) {
    const situacao = registro.situacao_tabagismo;

    if (categorias.includes(situacao)) {
      resultado[situacao]++;
    } else {
      resultado.sem_registro++;
    }
  }

  resultado.com_informacao =
    resultado.total -
    resultado.nao_informado -
    resultado.sem_registro;

  resultado.percentual_sem_fumar =
    resultado.com_informacao > 0
      ? Number(
          (resultado.sem_fumar /
            resultado.com_informacao * 100).toFixed(1)
        )
      : null;

  return resultado;
}

async function obterEvolucaoClinica(upaId = null) {
  const params = upaId === null ? [] : [upaId];
  const filtro = upaId === null ? '' : 'WHERE a.upa_id = ?';

  const [registros] = await pool.execute(
    `SELECT
       a.id AS acompanhamento_id,
       a.usuario_id,
       a.upa_id,
       a.status,
       p.situacao_tabagismo,
       DATE_FORMAT(
         p.data_atendimento, '%Y-%m-%d'
       ) AS ultimo_atendimento
     FROM acompanhamentos a
     LEFT JOIN prontuario_registros p
       ON p.id = (
         SELECT r.id
         FROM prontuario_registros r
         WHERE r.acompanhamento_id = a.id
           AND r.usuario_id = a.usuario_id
           AND r.upa_id = a.upa_id
           AND NOT EXISTS (
             SELECT 1
             FROM prontuario_registros c
             WHERE c.registro_anterior_id = r.id
           )
         ORDER BY r.data_atendimento DESC, r.id DESC
         LIMIT 1
       )
     ${filtro}`,
    params
  );

  const porSituacao = {};

  for (const status of [
    'em_tratamento',
    'pos_tratamento',
    'encerrado',
    'interrompido'
  ]) {
    porSituacao[status] = resumir(
      registros.filter(item => item.status === status)
    );
  }

  const filtroMensal =
    upaId === null ? '' : 'AND p.upa_id = ?';

  const [mensal] = await pool.execute(
    `SELECT
       DATE_FORMAT(p.data_atendimento, '%Y-%m') AS mes,
       COALESCE(
         p.situacao_tabagismo, 'nao_informado'
       ) AS situacao,
       COUNT(*) AS total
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
     ${filtroMensal}
     GROUP BY
       DATE_FORMAT(p.data_atendimento, '%Y-%m'),
       COALESCE(p.situacao_tabagismo, 'nao_informado')
     ORDER BY mes ASC`,
    params
  );

  const meses = {};

  for (const item of mensal) {
    if (!meses[item.mes]) {
      meses[item.mes] = {
        mes: item.mes,
        total: 0,
        fumando: 0,
        reduzindo: 0,
        sem_fumar: 0,
        recaida: 0,
        nao_informado: 0
      };
    }

    const situacao = categorias.includes(item.situacao)
      ? item.situacao
      : 'nao_informado';

    const quantidade = Number(item.total || 0);

    meses[item.mes][situacao] += quantidade;
    meses[item.mes].total += quantidade;
  }

  return {
    por_situacao_assistencial: porSituacao,
    acompanhamentos_ativos: resumir(
      registros.filter(item =>
        ['em_tratamento', 'pos_tratamento'].includes(item.status)
      )
    ),
    registros_clinicos_mensais: Object.values(meses)
  };
}

module.exports = { obterEvolucaoClinica };
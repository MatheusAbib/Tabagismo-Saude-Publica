const pool = require('../config/database');

function inteiro(valor, padrao, maximo) {
  const numero = Number(valor);

  return Number.isSafeInteger(numero) && numero > 0
    ? Math.min(numero, maximo)
    : padrao;
}

function dataValida(valor) {
  if (typeof valor !== 'string') return false;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(valor)) return false;

  const data = new Date(`${valor}T00:00:00Z`);

  return !Number.isNaN(data.getTime()) &&
    data.toISOString().slice(0, 10) === valor;
}

exports.listar = async (req, res) => {
  try {
    res.set('Cache-Control', 'no-store, private');

    const pagina = inteiro(req.query.page, 1, 100000);
    const limite = inteiro(req.query.limit, 15, 100);
    const offset = (pagina - 1) * limite;

    const filtros = [];
    const parametros = [];

    const busca = String(req.query.search || '').trim().slice(0, 150);
    const tipo = req.query.tipo;
    const acao = req.query.acao;
    const resultado = req.query.resultado;
    const upaId = Number(req.query.upaId);
    const responsavelId = Number(req.query.responsavelId);
    const inicio = req.query.inicio;
    const fim = req.query.fim;

    if (busca) {
      filtros.push(
        '(responsavel_nome LIKE ? OR descricao LIKE ? OR upa_nome LIKE ?)'
      );

      parametros.push(
        `%${busca}%`,
        `%${busca}%`,
        `%${busca}%`
      );
    }

    if (['administrador', 'enfermeira'].includes(tipo)) {
      filtros.push('responsavel_tipo = ?');
      parametros.push(tipo);
    }

    if (typeof acao === 'string' && /^[a-z_]{1,80}$/.test(acao)) {
      filtros.push('acao = ?');
      parametros.push(acao);
    }

    if (['sucesso', 'falha', 'negado'].includes(resultado)) {
      filtros.push('resultado = ?');
      parametros.push(resultado);
    }

    if (Number.isSafeInteger(upaId) && upaId > 0) {
      filtros.push('upa_id = ?');
      parametros.push(upaId);
    }

    if (
      Number.isSafeInteger(responsavelId) &&
      responsavelId > 0 &&
      ['administrador', 'enfermeira'].includes(tipo)
    ) {
      filtros.push('responsavel_id = ?');
      parametros.push(responsavelId);
    }

    if (
      (inicio && !dataValida(inicio)) ||
      (fim && !dataValida(fim)) ||
      (inicio && fim && inicio > fim)
    ) {
      return res.status(400).json({
        error: 'Período inválido.'
      });
    }

    if (inicio) {
      filtros.push('data_hora >= ?');
      parametros.push(inicio);
    }

    if (fim) {
      filtros.push('data_hora < DATE_ADD(?, INTERVAL 1 DAY)');
      parametros.push(fim);
    }

    const where = filtros.length
      ? `WHERE ${filtros.join(' AND ')}`
      : '';

    const [registros] = await pool.execute(
      `SELECT
         id,
         responsavel_id,
         responsavel_tipo,
         responsavel_nome,
         upa_id,
         upa_nome,
         acao,
         entidade,
         entidade_id,
         descricao,
         resultado,
         DATE_FORMAT(data_hora, '%Y-%m-%d %H:%i:%s') AS data_hora
       FROM auditoria
       ${where}
       ORDER BY data_hora DESC, id DESC
       LIMIT ${limite} OFFSET ${offset}`,
      parametros
    );

    const [contagem] = await pool.execute(
      `SELECT COUNT(*) AS total FROM auditoria ${where}`,
      parametros
    );

    const [estatisticas] = await pool.execute(
      `SELECT
         COUNT(*) AS total,
         COALESCE(SUM(DATE(data_hora) = CURDATE()), 0) AS hoje,
         COALESCE(SUM(responsavel_tipo = 'administrador'), 0) AS administradores,
         COALESCE(SUM(responsavel_tipo = 'enfermeira'), 0) AS enfermeiras,
         COALESCE(SUM(resultado = 'falha'), 0) AS falhas,
         COALESCE(SUM(resultado = 'negado'), 0) AS negados
       FROM auditoria`
    );

    const [acoes] = await pool.execute(
      `SELECT acao, MIN(descricao) AS descricao
       FROM auditoria
       GROUP BY acao
       ORDER BY descricao`
    );

    const [unidades] = await pool.execute(
      `SELECT upa_id AS id, MAX(upa_nome) AS nome
       FROM auditoria
       WHERE upa_id IS NOT NULL
       GROUP BY upa_id
       ORDER BY nome`
    );

    const [responsaveis] = await pool.execute(
      `SELECT responsavel_id AS id,
              responsavel_tipo AS tipo,
              MAX(responsavel_nome) AS nome
       FROM auditoria
       GROUP BY responsavel_id, responsavel_tipo
       ORDER BY nome`
    );

    const total = Number(contagem[0].total);

    return res.json({
      success: true,
      registros,
      total,
      totalPages: Math.ceil(total / limite),
      currentPage: pagina,
      estatisticas: estatisticas[0],
      filtros: {
        acoes,
        unidades,
        responsaveis
      }
    });
  } catch (_) {
    return res.status(500).json({
      error: 'Não foi possível consultar a auditoria.'
    });
  }
};
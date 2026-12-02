const pool = require('../config/database');

async function obterUnidade(req) {
  if (req.userTipo !== 'enfermeira' ||
      req.userTable !== 'enfermeiros') {
    return null;
  }

  const [rows] = await pool.execute(
    `SELECT id, upa_id
     FROM enfermeiros
     WHERE id = ?
       AND tipo_usuario = 'enfermeira'
       AND upa_id IS NOT NULL`,
    [req.userId]
  );

  return rows[0] || null;
}

const consultaBase = `
  FROM acompanhamentos a
  INNER JOIN usuarios u ON u.id = a.usuario_id
  LEFT JOIN matriculas m ON m.id = a.matricula_id
  LEFT JOIN turmas_concluidas tc ON tc.id = a.turma_concluida_id
  WHERE a.upa_id = ?
    AND a.id = (
      SELECT a2.id
      FROM acompanhamentos a2
      WHERE a2.usuario_id = a.usuario_id
        AND a2.upa_id = a.upa_id
      ORDER BY
        CASE
          WHEN a2.status IN ('em_tratamento', 'pos_tratamento')
            AND a2.data_encerramento IS NULL THEN 0
          ELSE 1
        END,
        a2.id DESC
      LIMIT 1
    )
`;

exports.listar = async (req, res) => {
  try {
    const profissional = await obterUnidade(req);

    if (!profissional) {
      return res.status(403).json({
        error: 'Acesso não autorizado.'
      });
    }

    const page = Number(req.query.page || 1);
    const limit = Number(req.query.limit || 10);
    const status = req.query.status || '';
    const search = String(req.query.search || '').trim();

    const statusPermitidos = [
      '',
      'em_tratamento',
      'pos_tratamento',
      'encerrado',
      'interrompido'
    ];

    if (!Number.isSafeInteger(page) ||
        page < 1 ||
        page > 100000 ||
        !Number.isSafeInteger(limit) ||
        limit < 1 ||
        limit > 100 ||
        search.length > 150 ||
        !statusPermitidos.includes(status)) {
      return res.status(400).json({
        error: 'Filtros inválidos.'
      });
    }

    let filtros = '';
    const parametros = [profissional.upa_id];

    if (status) {
      filtros += ' AND a.status = ?';
      parametros.push(status);
    }

    if (search) {
      filtros += ` AND (
        u.nome_completo LIKE ?
        OR u.email LIKE ?
      )`;

      parametros.push(`%${search}%`, `%${search}%`);
    }

    const [usuarios] = await pool.query(
      `SELECT
         u.id,
         u.nome_completo,
         u.email,
         u.telefone,
         u.cpf,
         u.idade,
         u.created_at,
         a.id AS acompanhamento_id,
         a.status AS status_acompanhamento,
         a.matricula_id,
         a.turma_concluida_id,
         a.origem_data_inicio,
         DATE_FORMAT(a.data_inicio, '%Y-%m-%d') AS data_inicio,
         DATE_FORMAT(
           a.data_inicio_pos_tratamento,
           '%Y-%m-%d'
         ) AS data_inicio_pos_tratamento,
         DATE_FORMAT(
           a.data_encerramento,
           '%Y-%m-%d'
         ) AS data_encerramento,
         m.status AS status_matricula,
         COALESCE(tc.turma_horario, m.turma_horario) AS turma_horario,
         m.escolaridade,
         m.score_fagestrom,
         m.medicamento,
         m.comorbidades
       ${consultaBase}
       ${filtros}
       ORDER BY u.nome_completo ASC, u.id ASC
       LIMIT ? OFFSET ?`,
      [...parametros, limit, (page - 1) * limit]
    );

    const [contagem] = await pool.execute(
      `SELECT COUNT(*) AS total
       ${consultaBase}
       ${filtros}`,
      parametros
    );

    const total = Number(contagem[0].total || 0);

    res.set('Cache-Control', 'no-store, private');

    return res.json({
      success: true,
      usuarios,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit)
    });
  } catch (error) {
    console.error(
      'Erro ao listar acompanhamentos:',
      error.code || error.name
    );

    return res.status(500).json({
      error: 'Não foi possível consultar os acompanhamentos.'
    });
  }
};

exports.contadores = async (req, res) => {
  try {
    const profissional = await obterUnidade(req);

    if (!profissional) {
      return res.status(403).json({
        error: 'Acesso não autorizado.'
      });
    }

    const [rows] = await pool.execute(
      `SELECT
         COUNT(*) AS total,
         COUNT(CASE WHEN a.status = 'em_tratamento'
           THEN 1 END) AS em_tratamento,
         COUNT(CASE WHEN a.status = 'pos_tratamento'
           THEN 1 END) AS pos_tratamento,
         COUNT(CASE WHEN a.status = 'encerrado'
           THEN 1 END) AS encerrado,
         COUNT(CASE WHEN a.status = 'interrompido'
           THEN 1 END) AS interrompido
       ${consultaBase}`,
      [profissional.upa_id]
    );

    res.set('Cache-Control', 'no-store, private');

    return res.json({
      success: true,
      total: Number(rows[0].total || 0),
      em_tratamento: Number(rows[0].em_tratamento || 0),
      pos_tratamento: Number(rows[0].pos_tratamento || 0),
      encerrado: Number(rows[0].encerrado || 0),
      interrompido: Number(rows[0].interrompido || 0)
    });
  } catch (error) {
    console.error(
      'Erro ao contar acompanhamentos:',
      error.code || error.name
    );

    return res.status(500).json({
      error: 'Não foi possível consultar os indicadores.'
    });
  }
};

exports.encerrar = async (req, res) => {
  res.set('Cache-Control', 'no-store, private');

  if (req.userTipo !== 'enfermeira' ||
      req.userTable !== 'enfermeiros') {
    return res.status(403).json({
      error: 'Acesso não autorizado.'
    });
  }

  const acompanhamentoId = Number(req.params.id);
  const { status, motivo } = req.body || {};

  if (!Number.isSafeInteger(acompanhamentoId) ||
      acompanhamentoId <= 0 ||
      acompanhamentoId > 2147483647 ||
      !['encerrado', 'interrompido'].includes(status) ||
      typeof motivo !== 'string' ||
      !motivo.trim() ||
      motivo.trim().length > 2000) {
    return res.status(400).json({
      error: 'Informe uma situação e uma justificativa válidas.'
    });
  }

  let connection;

  try {
    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [profissionais] = await connection.execute(
      `SELECT id, upa_id
       FROM enfermeiros
       WHERE id = ?
         AND tipo_usuario = 'enfermeira'
         AND upa_id IS NOT NULL
       FOR UPDATE`,
      [req.userId]
    );

    if (!profissionais.length) {
      await connection.rollback();

      return res.status(403).json({
        error: 'Profissional sem unidade vinculada.'
      });
    }

    const profissional = profissionais[0];

    const [acompanhamentos] = await connection.execute(
      `SELECT id, usuario_id, status, data_encerramento
       FROM acompanhamentos
       WHERE id = ?
         AND upa_id = ?
       FOR UPDATE`,
      [acompanhamentoId, profissional.upa_id]
    );

    if (!acompanhamentos.length) {
      await connection.rollback();

      return res.status(404).json({
        error: 'Acompanhamento não encontrado nesta unidade.'
      });
    }

    const acompanhamento = acompanhamentos[0];

    if (acompanhamento.status !== 'pos_tratamento' ||
        acompanhamento.data_encerramento !== null) {
      await connection.rollback();

      return res.status(409).json({
        error: 'Este acompanhamento não está disponível para encerramento.'
      });
    }

    const acompanhamentoService = require(
      '../services/acompanhamentoService'
    );

    await acompanhamentoService.finalizar(
      connection,
      acompanhamentoId,
      profissional.upa_id,
      profissional.id,
      status,
      motivo.trim()
    );

    const titulo = status === 'encerrado'
      ? 'Acompanhamento encerrado'
      : 'Acompanhamento interrompido';

    const mensagem = status === 'encerrado'
      ? 'Seu acompanhamento foi encerrado pela equipe de saúde. Seus registros continuam disponíveis para consulta.'
      : 'Seu acompanhamento foi interrompido. Entre em contato com a unidade de saúde para orientações sobre a continuidade do cuidado.';

    await connection.execute(
      `INSERT INTO notificacoes (
         usuario_id,
         titulo,
         mensagem,
         tipo,
         acao_url
       ) VALUES (?, ?, ?, ?, ?)`,
      [
        acompanhamento.usuario_id,
        titulo,
        mensagem,
        'info',
        null
      ]
    );

    await connection.commit();

    return res.json({
      success: true,
      message: status === 'encerrado'
        ? 'Acompanhamento encerrado com sucesso.'
        : 'Acompanhamento interrompido com sucesso.',
      acompanhamento_id: acompanhamentoId,
      status
    });
  } catch (error) {
    if (connection) {
      await connection.rollback();
    }

    console.error(
      'Erro ao finalizar acompanhamento:',
      error.code || error.name
    );

    return res.status(500).json({
      error: 'Não foi possível finalizar o acompanhamento.'
    });
  } finally {
    if (connection) {
      connection.release();
    }
  }
};
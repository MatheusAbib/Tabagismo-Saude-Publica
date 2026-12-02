const possuiHistorico = async (connection, turma) => {
  const horario = `${turma.dia_semana} - ${turma.horario}`;

  const consultas = [
    ['SELECT id FROM cronograma WHERE turma_id = ? LIMIT 1 FOR UPDATE', [turma.id]],
    ['SELECT id FROM prontuario_registros WHERE turma_id = ? LIMIT 1 FOR UPDATE', [turma.id]],
    [`SELECT id FROM matriculas
      WHERE upa_id = ?
        AND (turma_horario = ? OR segunda_opcao_turma = ?)
      LIMIT 1 FOR UPDATE`, [turma.upa_id, horario, horario]],
    [`SELECT id FROM turmas_concluidas
      WHERE upa_id = ? AND turma_horario = ?
      LIMIT 1 FOR UPDATE`, [turma.upa_id, horario]]
  ];

  for (const [sql, parametros] of consultas) {
    const [registros] = await connection.execute(sql, parametros);

    if (registros.length) return true;
  }

  return Number(turma.vagas_ocupadas) > 0;
};

module.exports = { possuiHistorico };
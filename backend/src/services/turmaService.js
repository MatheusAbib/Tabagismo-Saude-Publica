const diasSemana = [
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo'
];

const minutos = valor => {
  if (typeof valor !== 'string' ||
      !/^([01]\d|2[0-3]):[0-5]\d$/.test(valor)) {
    return null;
  }

  const [hora, minuto] = valor.split(':').map(Number);
  return hora * 60 + minuto;
};

const periodoFuncionamento = (funcionamento, dia) => {
  if (typeof funcionamento !== 'string' ||
      !diasSemana.includes(dia)) return null;

  if (funcionamento.startsWith('Personalizado: ')) {
    const periodos = funcionamento.slice(15).split('; ');
    const periodo = periodos.find(p => p.startsWith(`${dia}: `));

    return periodo ? periodo.slice(dia.length + 2) : null;
  }

  let dias;

  if (funcionamento.includes('Segunda a Sexta')) {
    dias = diasSemana.slice(0, 5);
  } else if (funcionamento.includes('Segunda a Sábado')) {
    dias = diasSemana.slice(0, 6);
  } else if (funcionamento.includes('Domingo a Domingo') ||
             funcionamento === '24 horas') {
    dias = diasSemana;
  } else if (funcionamento.includes('Segunda, Quarta e Sexta')) {
    dias = [diasSemana[0], diasSemana[2], diasSemana[4]];
  } else if (funcionamento.includes('Terça e Quinta')) {
    dias = [diasSemana[1], diasSemana[3]];
  } else {
    return null;
  }

  if (!dias.includes(dia)) return null;

  if (funcionamento.includes('24 horas')) return '24 horas';

  const match = funcionamento.match(/(\d{1,2})h\s*às\s*(\d{1,2})h/);

  if (!match) return null;

  return `${match[1].padStart(2, '0')}:00 - ${match[2].padStart(2, '0')}:00`;
};

const turmaDentroDoFuncionamento = (funcionamento, dia, horario) => {
  if (typeof horario !== 'string') return false;

  const partes = horario.split(' - ');

  if (partes.length !== 2) return false;

  const inicio = minutos(partes[0]);
  const fim = minutos(partes[1]);

  if (inicio === null || fim === null || inicio >= fim) return false;

  const periodo = periodoFuncionamento(funcionamento, dia);

  if (!periodo) return false;
  if (periodo === '24 horas') return true;

  const limites = periodo.split(' - ');

  if (limites.length !== 2) return false;

  const abertura = minutos(limites[0]);
  const fechamento = minutos(limites[1]);

  if (abertura === null || fechamento === null ||
      abertura === fechamento) return false;

  if (fechamento < abertura) {
    return inicio >= abertura;
  }

  return inicio >= abertura && fim <= fechamento;
};

const validarTurmas = (funcionamento, turmas) => {
  if (!Array.isArray(turmas)) {
    return 'Lista de turmas inválida.';
  }

  const horarios = new Set();

  for (const turma of turmas) {
    if (!turma || typeof turma !== 'object') {
      return 'Dados da turma inválidos.';
    }

    const { dia_semana, horario } = turma;
    const vagas = Number(turma.vagas_totais ?? 4);

    if (!Number.isSafeInteger(vagas) || vagas <= 0) {
      return 'Quantidade de vagas inválida.';
    }

    if (!turmaDentroDoFuncionamento(funcionamento, dia_semana, horario)) {
      return `O horário ${horario} de ${dia_semana} está inválido ou fora do funcionamento da unidade.`;
    }

    const chave = `${dia_semana}|${horario}`;

    if (horarios.has(chave)) {
      return `Já existe uma turma em ${dia_semana}, das ${horario}.`;
    }

    horarios.add(chave);
  }

  return null;
};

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

const horarioDentroDoFuncionamento = (funcionamento, data, horario) => {
  const dia = new Date(`${data}T00:00:00Z`).getUTCDay();
  const nomeDia = diasSemana[(dia + 6) % 7];
  const periodo = periodoFuncionamento(funcionamento, nomeDia);
  const hora = minutos(horario);

  if (hora === null) return false;
  if (periodo === '24 horas') return true;

  if (periodo) {
    const limites = periodo.split(' - ');
    const abertura = minutos(limites[0]);
    const fechamento = minutos(limites[1]);

    if (abertura !== null && fechamento !== null) {
      if (fechamento > abertura &&
          hora >= abertura && hora < fechamento) {
        return true;
      }

      if (fechamento < abertura && hora >= abertura) {
        return true;
      }
    }
  }

  const diaAnterior = diasSemana[(dia + 5) % 7];
  const periodoAnterior = periodoFuncionamento(funcionamento, diaAnterior);

  if (!periodoAnterior || periodoAnterior === '24 horas') return false;

  const limites = periodoAnterior.split(' - ');
  const abertura = minutos(limites[0]);
  const fechamento = minutos(limites[1]);

  return abertura !== null &&
    fechamento !== null &&
    fechamento < abertura &&
    hora < fechamento;
};

module.exports = {
  horarioDentroDoFuncionamento,
  possuiHistorico,
  turmaDentroDoFuncionamento,
  validarTurmas
};
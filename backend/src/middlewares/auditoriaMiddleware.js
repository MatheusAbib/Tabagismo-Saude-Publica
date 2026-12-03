const pool = require('../config/database');
const auditoria = require('../services/auditoriaService');

const regras = {
  admin: [
    ['GET', '/usuarios/:id', 'consultar_ficha', 'usuario', 'Consulta da ficha do usuário'],
    ['PUT', '/usuarios/:id', 'atualizar_usuario', 'usuario', 'Alteração de usuário'],
    ['PUT', '/matricula', 'atualizar_matricula', 'matricula', 'Alteração de matrícula'],
    ['POST', '/upas', 'criar_upa', 'upa', 'Cadastro de unidade'],
    ['PUT', '/upas/:id', 'atualizar_upa', 'upa', 'Alteração de unidade'],
    ['DELETE', '/upas/:id', 'excluir_upa', 'upa', 'Exclusão de unidade'],
    ['POST', '/enfermeiras', 'criar_enfermeira', 'enfermeira', 'Cadastro de enfermeira'],
    ['PUT', '/enfermeiras/:id', 'atualizar_enfermeira', 'enfermeira', 'Alteração de enfermeira'],
    ['DELETE', '/enfermeiras/:id', 'excluir_enfermeira', 'enfermeira', 'Exclusão de enfermeira'],
    ['POST', '/turmas', 'criar_turma', 'turma', 'Cadastro de turma'],
    ['PUT', '/turmas/:id', 'atualizar_turma', 'turma', 'Alteração de turma'],
    ['DELETE', '/turmas/:id', 'excluir_turma', 'turma', 'Exclusão de turma'],
    ['POST', '/upas-com-turmas', 'criar_upa', 'upa', 'Cadastro de unidade com turmas'],
    ['PUT', '/upas-com-turmas/:id', 'atualizar_upa', 'upa', 'Alteração de unidade com turmas'],
    ['GET', '/auditoria', 'consultar_auditoria', 'auditoria', 'Consulta do histórico de auditoria']
  ],
  enfermeira: [
    ['GET', '/solicitacoes', 'consultar_solicitacoes_pos', 'acompanhamento', 'Consulta de solicitações de pós-tratamento'],
    ['POST', '/solicitacoes/:id/resolver', 'resolver_solicitacao_pos', 'solicitacao', 'Resolução de solicitação de pós-tratamento'],
    ['GET', '/acompanhamentos/:acompanhamentoId/agendamentos', 'consultar_agendamentos', 'acompanhamento', 'Consulta de retornos'],
    ['POST', '/acompanhamentos/:acompanhamentoId/agendamentos', 'criar_agendamento', 'agendamento', 'Agendamento de retorno'],
    ['POST', '/agendamentos/:id/reagendar', 'reagendar_retorno', 'agendamento', 'Reagendamento de retorno'],
    ['POST', '/agendamentos/:id/cancelar', 'cancelar_agendamento', 'agendamento', 'Cancelamento de retorno'],
    ['POST', '/agendamentos/:id/falta', 'registrar_falta_retorno', 'agendamento', 'Registro de nao comparecimento'],
    ['GET', '/usuarios/:id', 'consultar_ficha', 'usuario', 'Consulta da ficha do paciente'],
    ['GET', '/acompanhamentos', 'consultar_acompanhamentos', 'acompanhamento', 'Consulta dos acompanhamentos assistenciais'],
    ['GET', '/acompanhamentos/contadores', 'consultar_indicadores_assistenciais', 'acompanhamento', 'Consulta dos indicadores assistenciais'],
    ['POST', '/acompanhamentos/:id/encerrar', 'encerrar_acompanhamento', 'acompanhamento', 'Finalização do acompanhamento assistencial'],
    ['PUT', '/matricula-status', 'atualizar_matricula', 'matricula', 'Alteração de matrícula'],
    ['POST', '/presenca', 'registrar_presenca', 'matricula', 'Registro individual de frequência'],
    ['POST', '/presencas-lote', 'registrar_presencas_lote', 'presenca', 'Registro coletivo de frequência'],
    ['GET', '/presencas/:matriculaId', 'consultar_frequencia', 'matricula', 'Consulta de frequência individual'],
    ['GET', '/presencas/estatisticas/:matriculaId', 'consultar_frequencia', 'matricula', 'Consulta de estatísticas de frequência'],
    ['GET', '/historico-presencas', 'consultar_frequencia', 'presenca', 'Consulta do histórico de frequência'],
    ['GET', '/historico-usuarios', 'consultar_historico', 'usuario', 'Consulta do histórico de usuários'],
    ['GET', '/historico-detalhado', 'consultar_historico', 'usuario', 'Consulta do histórico detalhado'],
    ['POST', '/encerrar-turma', 'encerrar_turma', 'turma_concluida', 'Encerramento de turma'],
    ['POST', '/cronograma', 'criar_aula', 'cronograma', 'Cadastro de aula'],
    ['DELETE', '/cronograma/:id', 'excluir_aula', 'cronograma', 'Exclusão de aula'],
    ['GET', '/turmas-concluidas/:id', 'consultar_turma_concluida', 'turma_concluida', 'Consulta de turma concluída'],
    ['GET', '/prontuario/registro/:id', 'consultar_prontuario', 'prontuario', 'Consulta de registro clínico'],
    ['GET', '/prontuario/:usuarioId', 'consultar_prontuario', 'usuario', 'Consulta de prontuário individual'],
    ['POST', '/prontuario', 'criar_prontuario', 'prontuario', 'Registro de atendimento'],
    ['POST', '/prontuario/:id/correcao', 'corrigir_prontuario', 'prontuario', 'Correção de registro clínico'],
    ['PUT', '/change-password', 'alterar_senha', 'conta', 'Alteração de senha profissional']
  ]
};

function localizarRegra(req, area) {
  const caminho = req.path.split('/').filter(Boolean);

  for (const regra of regras[area] || []) {
    if (regra[0] !== req.method) continue;

    const partes = regra[1].split('/').filter(Boolean);

    if (partes.length !== caminho.length) continue;

    const corresponde = partes.every((parte, indice) =>
      parte.startsWith(':') || parte === caminho[indice]
    );

    if (!corresponde) continue;

    const parametros = {};

    partes.forEach((parte, indice) => {
      if (parte.startsWith(':')) {
        parametros[parte.slice(1)] = caminho[indice];
      }
    });

    return {
      acao: regra[2],
      entidade: regra[3],
      descricao: regra[4],
      parametros
    };
  }

  return null;
}

async function obterUnidade(entidade, id) {
  if (!id) return null;

  const consultas = {
    upa: 'SELECT id AS upa_id, nome AS upa_nome FROM upas WHERE id = ?',
    turma: 'SELECT u.id AS upa_id, u.nome AS upa_nome FROM turmas t JOIN upas u ON u.id = t.upa_id WHERE t.id = ?',
    matricula: 'SELECT upa_id, upa_nome FROM matriculas WHERE id = ?',
    enfermeira: 'SELECT u.id AS upa_id, u.nome AS upa_nome FROM enfermeiros e JOIN upas u ON u.id = e.upa_id WHERE e.id = ?',
    cronograma: 'SELECT u.id AS upa_id, u.nome AS upa_nome FROM cronograma c JOIN turmas t ON t.id = c.turma_id JOIN upas u ON u.id = t.upa_id WHERE c.id = ?',
    turma_concluida: 'SELECT upa_id, upa_nome FROM turmas_concluidas WHERE id = ?'
  };

  const sql = consultas[entidade];

  if (!sql) return null;

  const [rows] = await pool.execute(sql, [id]);

  return rows[0] || null;
}

function protegerEAuditar(area) {
  return async (req, res, next) => {
    try {
      const responsavel = await auditoria.identificarResponsavel(req);
      const regra = localizarRegra(req, area);

      const autorizado = responsavel && (
        (area === 'admin' && responsavel.tipo === 'administrador') ||
        (area === 'enfermeira' && responsavel.tipo === 'enfermeira')
      );

      if (!autorizado) {
        if (responsavel && regra) {
          await auditoria.registrar({
            responsavel,
            ...regra,
            resultado: 'negado'
          });
        }

        return res.status(403).json({
          error: 'Acesso não autorizado.'
        });
      }

      if (!regra) return next();

      const body = req.body || {};

      let entidadeId = auditoria.validarId(
        regra.parametros.id ??
        regra.parametros.usuarioId ??
        regra.parametros.acompanhamentoId ??
        regra.parametros.matriculaId ??
        (regra.entidade === 'matricula' ? body.matriculaId : null)
      );

      let unidade = responsavel.tipo === 'administrador'
        ? await obterUnidade(regra.entidade, entidadeId)
        : null;

      const jsonOriginal = res.json.bind(res);
      let processando = false;

      res.json = function (dados) {
        if (processando) return res;

        processando = true;

        const concluir = async () => {
          const status = res.statusCode;

          const resultado =
            status === 401 || status === 403
              ? 'negado'
              : status >= 400 || dados?.success === false || dados?.error
                ? 'falha'
                : 'sucesso';

          if (resultado === 'sucesso') {
            entidadeId = auditoria.validarId(
              dados?.id ??
              dados?.turma_concluida_id ??
              (regra.entidade === 'acompanhamento' ? dados?.acompanhamento_id : null) ??
              entidadeId
            );

            if (!unidade && responsavel.tipo === 'administrador') {
              unidade = await obterUnidade(
                regra.entidade,
                entidadeId
              );
            }
          }

          let acao = regra.acao;
          let descricao = regra.descricao;

          if (
            resultado === 'sucesso' &&
            regra.acao === 'encerrar_acompanhamento'
          ) {
            if (dados?.status === 'interrompido') {
              acao = 'interromper_acompanhamento';
              descricao = 'Interrupção do acompanhamento assistencial';
            } else if (dados?.status === 'encerrado') {
              descricao = 'Encerramento do acompanhamento assistencial';
            }
          }

          await auditoria.registrar({
            responsavel,
            acao,
            entidade: regra.entidade,
            entidadeId,
            descricao,
            resultado,
            upaId: unidade?.upa_id,
            upaNome: unidade?.upa_nome
          });
        };

        concluir()
          .catch(() => {
            console.error('Falha ao persistir registro de auditoria.');
          })
          .finally(() => {
            jsonOriginal(dados);
          });

        return res;
      };

      next();
    } catch (_) {
      return res.status(500).json({
        error: 'Não foi possível verificar as permissões.'
      });
    }
  };
}

module.exports = protegerEAuditar;
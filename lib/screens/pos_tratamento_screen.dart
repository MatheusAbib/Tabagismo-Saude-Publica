import 'package:tabagismo_app/widgets/shared/solicitacoes_pos_tratamento_widget.dart';
import 'package:tabagismo_app/services/solicitacao_pos_tratamento_service.dart';
import 'package:tabagismo_app/services/agendamento_pos_tratamento_service.dart';
import 'package:tabagismo_app/services/prontuario_service.dart';
import 'package:tabagismo_app/widgets/shared/modals/modals.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/widgets/header/header_widget.dart';
import 'package:tabagismo_app/widgets/footer_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/meu_acompanhamento_modal.dart';

class PosTratamentoScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(String)? onNameUpdated;

  const PosTratamentoScreen({
    super.key,
    required this.userData,
    this.onNameUpdated,
  });

  @override
  State<PosTratamentoScreen> createState() => _PosTratamentoScreenState();
}

class _PosTratamentoScreenState extends State<PosTratamentoScreen> {
  static const _base = Color(0xFFFAF8F3);
  static const _verde = Color(0xFF2F7A63);
  static const _azul = Color(0xFF426E8C);
  static const _terra = Color(0xFF8F4A2C);
  static const _texto = Color(0xFF333333);
  static const _secundario = Color(0xFF4E4E4E);

  Map<String, dynamic>? _acompanhamento;
  bool _carregando = true;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erro = false;
      _acompanhamento = null;
      _retornos = [];
      _atendimentos = [];
      _erroRetornos = false;
      _erroAtendimentos = false;
    });

    try {
      final resposta = await AuthService().verificarMatriculaAtiva();

      if (resposta['hasPostTreatment'] is! bool) {
        throw StateError('Resposta indisponível');
      }

      Map<String, dynamic>? acompanhamento;

      if (resposta['hasPostTreatment'] == true) {
        final lista = resposta['acompanhamentos'];

        if (lista is List) {
          for (final item in lista.whereType<Map>()) {
            if (item['status'] == 'pos_tratamento') {
              acompanhamento = Map<String, dynamic>.from(item);
              break;
            }
          }
        }

        final atual = resposta['acompanhamento'];

        if (acompanhamento == null &&
            atual is Map &&
            atual['status'] == 'pos_tratamento') {
          acompanhamento = Map<String, dynamic>.from(atual);
        }

        if (acompanhamento == null) {
          throw StateError('Acompanhamento indisponível');
        }
      }

      if (acompanhamento != null) {
        final id = int.parse('${acompanhamento['id']}');

        await Future.wait([_carregarRetornos(id), _carregarAtendimentos(id)]);
      }

      if (!mounted) return;

      setState(() {
        _acompanhamento = acompanhamento;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = true;
        _carregando = false;
      });
    }
  }

  TextStyle _estilo(
    double tamanho, {
    Color cor = _texto,
    FontWeight peso = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: tamanho,
      color: cor,
      fontWeight: peso,
      height: 1.5,
    );
  }

  String _data(dynamic valor) {
    final texto = valor?.toString() ?? '';
    final data = DateTime.tryParse(texto);

    if (data != null) {
      return '${data.day.toString().padLeft(2, '0')}/'
          '${data.month.toString().padLeft(2, '0')}/${data.year}';
    }

    if (RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(texto)) {
      return texto;
    }

    return 'Não informada';
  }

  String _valor(dynamic valor) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? 'Não informado' : texto;
  }

  Widget _icone(IconData icone, Color cor) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icone, color: cor, size: 23),
    );
  }

  Widget _titulo(String categoria, String titulo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          categoria,
          style: _estilo(10, cor: _azul, peso: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(titulo, style: _estilo(25, peso: FontWeight.w600)),
      ],
    );
  }

  final _retornosService = AgendamentoPosTratamentoService();
  final _prontuarioService = ProntuarioService();

  List<Map<String, dynamic>> _retornos = [];
  List<Map<String, dynamic>> _atendimentos = [];

  bool _erroRetornos = false;
  bool _erroAtendimentos = false;

  Future<void> _carregarRetornos(int id) async {
    try {
      final resposta = await _retornosService.listarPaciente(id);

      if (resposta['success'] != true) {
        throw StateError('Retornos indisponíveis');
      }

      _retornos = List<Map<String, dynamic>>.from(
        resposta['agendamentos'] ?? [],
      );
    } catch (_) {
      _erroRetornos = true;
    }
  }

  Future<void> _carregarAtendimentos(int id) async {
    try {
      final resposta = await _prontuarioService.listarMeuProntuario();

      if (resposta['success'] != true) {
        throw StateError('Atendimentos indisponíveis');
      }

      final registros = List<Map<String, dynamic>>.from(
        resposta['registros'] ?? [],
      );

      _atendimentos = registros.where((item) {
        return '${item['acompanhamento_id']}' == '$id' &&
            item['tipo_atendimento'] == 'pos_tratamento';
      }).toList();
    } catch (_) {
      _erroAtendimentos = true;
    }
  }

  bool _corrigido(Map<String, dynamic> registro) {
    final valor = registro['possui_correcao'];
    return valor == true || '$valor' == '1';
  }

  int? _id(dynamic valor) => int.tryParse('$valor');

  List<Map<String, dynamic>> _cadeiaRegistro(dynamic registroId) {
    final cadeia = <Map<String, dynamic>>[];
    final visitados = <int>{};
    var id = _id(registroId);

    while (id != null && visitados.add(id)) {
      final encontrados = _atendimentos
          .where((item) => _id(item['id']) == id)
          .toList();

      if (encontrados.isEmpty) break;

      cadeia.add(encontrados.first);

      final correcoes =
          _atendimentos
              .where((item) => _id(item['registro_anterior_id']) == id)
              .toList()
            ..sort((a, b) => (_id(b['id']) ?? 0).compareTo(_id(a['id']) ?? 0));

      id = correcoes.isEmpty ? null : _id(correcoes.first['id']);
    }

    return cadeia;
  }

  DateTime? _momentoRetorno(Map<String, dynamic> retorno) {
    final horario = '${retorno['horario']}';
    final hora = horario.length == 5 ? '$horario:00' : horario;

    return DateTime.tryParse('${retorno['data_agendamento']}T$hora');
  }

  String _horario(Map<String, dynamic> retorno) {
    final valor = '${retorno['horario'] ?? ''}';
    return valor.length >= 5 ? valor.substring(0, 5) : valor;
  }

  String _situacao(Map<String, dynamic> registro) {
    const situacoes = {
      'fumando': 'Fumando',
      'reduzindo': 'Reduzindo o consumo',
      'sem_fumar': 'Sem fumar',
      'recaida': 'Recaída',
      'nao_informado': 'Não informado',
    };

    return situacoes[registro['situacao_tabagismo']] ?? 'Não informado';
  }

  Future<void> _cancelarRetorno(Map<String, dynamic> retorno) async {
    final motivo = TextEditingController();
    String opcao = 'apenas';
    bool salvando = false;
    String? erro;

    final resultado = await AppModal.show<bool>(
      context,
      barrierDismissible: false,
      builder: (modalContext) => StatefulBuilder(
        builder: (context, atualizar) => PopScope(
          canPop: !salvando,
          child: AppModal(
            maxWidth: 560,
            expandWidth: true,
            header: ModalHeader(
              icon: Icons.event_busy_outlined,
              title: 'Cancelar atendimento',
              subtitle:
                  '${_data(retorno['data_agendamento'])} às ${_horario(retorno)}',
              iconColor: ModalTheme.danger,
              iconBackground: ModalTheme.dangerSoft,
              closeEnabled: !salvando,
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'O que deseja fazer após cancelar este atendimento?',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: opcao,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Escolha uma opção',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'apenas',
                      child: Text('Apenas cancelar'),
                    ),
                    DropdownMenuItem(
                      value: 'novo_atendimento',
                      child: Text('Cancelar e solicitar novo retorno'),
                    ),
                    DropdownMenuItem(
                      value: 'encerramento',
                      child: Text('Cancelar e solicitar encerramento'),
                    ),
                  ],
                  onChanged: salvando
                      ? null
                      : (valor) => atualizar(() => opcao = valor!),
                ),
                const SizedBox(height: 12),
                Text(
                  opcao == 'encerramento'
                      ? 'Seu pós-tratamento continuará ativo até a avaliação da equipe.'
                      : opcao == 'novo_atendimento'
                      ? 'A equipe receberá uma solicitação para agendar outro atendimento.'
                      : 'Seu pós-tratamento permanecerá ativo.',
                  style: _estilo(13, cor: _secundario),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: motivo,
                  enabled: !salvando,
                  maxLines: 4,
                  maxLength: 2000,
                  onChanged: (_) => atualizar(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Motivo *',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                if (erro != null)
                  Text(erro!, style: _estilo(13, cor: ModalTheme.danger)),
              ],
            ),
            footer: ModalFooter(
              actions: [
                ModalActionButton(
                  label: 'Voltar',
                  variant: ModalButtonVariant.secondary,
                  onPressed: salvando
                      ? null
                      : () => Navigator.of(modalContext).pop(),
                ),
                ModalActionButton(
                  label: salvando ? 'Salvando...' : 'Confirmar cancelamento',
                  icon: Icons.event_busy_outlined,
                  variant: ModalButtonVariant.danger,
                  loading: salvando,
                  onPressed: salvando || motivo.text.trim().isEmpty
                      ? null
                      : () async {
                          atualizar(() {
                            salvando = true;
                            erro = null;
                          });

                          try {
                            final resposta =
                                await SolicitacaoPosTratamentoService()
                                    .cancelarAtendimento(
                                      int.parse('${retorno['id']}'),
                                      motivo.text.trim(),
                                      opcao == 'apenas'
                                          ? null
                                          : {
                                              'tipo': opcao,
                                              'motivo': motivo.text.trim(),
                                            },
                                    );

                            if (resposta['success'] != true) {
                              throw Exception(
                                resposta['error'] ??
                                    'Não foi possível cancelar.',
                              );
                            }

                            if (modalContext.mounted) {
                              Navigator.of(modalContext).pop(true);
                            }
                          } catch (e) {
                            if (!modalContext.mounted) return;

                            atualizar(() {
                              salvando = false;
                              erro = e.toString().replaceFirst(
                                'Exception: ',
                                '',
                              );
                            });
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    motivo.dispose();

    if (resultado == true && mounted) {
      await _carregar();
    }
  }

  Widget _painel(
    List<Widget> filhos, {
    Color fundo = Colors.white,
    Color borda = const Color(0xFFE4E0D6),
    double padding = 20,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: filhos,
      ),
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        texto,
        style: _estilo(11, cor: cor, peso: FontWeight.w600),
      ),
    );
  }

  Widget _secao(String titulo) {
    return Text(titulo, style: _estilo(19, peso: FontWeight.w600));
  }

  Widget _informacao(IconData icone, String rotulo, String valor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: _verde, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: _estilo(12, cor: _secundario)),
              const SizedBox(height: 3),
              Text(valor, style: _estilo(14, peso: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _resumo() {
    return _painel(
      [
        Row(
          children: [
            _icone(Icons.health_and_safety_outlined, _verde),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _secao('Meu acompanhamento'),
                  const SizedBox(height: 3),
                  Text(
                    'Pós-tratamento ativo',
                    style: _estilo(12, cor: _verde, peso: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: Color(0xFFC5DBD0)),
        const SizedBox(height: 12),
        _informacao(
          Icons.local_hospital_outlined,
          'Unidade responsável',
          _valor(_acompanhamento?['upa_nome']),
        ),
        const SizedBox(height: 16),
        _informacao(
          Icons.calendar_today_outlined,
          'Início do pós-tratamento',
          _data(_acompanhamento?['data_inicio_pos_tratamento']),
        ),
      ],
      fundo: const Color(0xFFE1F0E8),
      borda: const Color(0xFFC5DBD0),
    );
  }

  Widget _erroConsulta() {
    return _painel([
      Text('Não foi possível consultar os atendimentos.', style: _estilo(13)),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _carregar,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Tentar novamente'),
        ),
      ),
    ]);
  }

  Widget _vazio(IconData icone, String titulo, String descricao) {
    return _painel([
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(icone, _azul),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: _estilo(14, peso: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(descricao, style: _estilo(13, cor: _secundario)),
              ],
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _botaoDetalhes(Map<String, dynamic> registro) {
    return OutlinedButton.icon(
      onPressed: () => MeuAcompanhamentoModal.showDetalhes(context, registro),
      icon: const Icon(Icons.visibility_outlined, size: 17),
      label: const Text('Ver atendimento'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _azul,
        side: const BorderSide(color: ModalTheme.border),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }

  Widget _linhaAtendimento({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String subtitulo,
    required String status,
    String? descricao,
    Widget? acao,
    VoidCallback? onTap,
  }) {
    final identificacao = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _icone(icone, cor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(titulo, style: _estilo(14, peso: FontWeight.w600)),
                  _selo(status, cor),
                ],
              ),
              const SizedBox(height: 4),
              Text(subtitulo, style: _estilo(12, cor: _secundario)),
              if (descricao != null && descricao.trim().isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(descricao, style: _estilo(13, cor: _secundario)),
              ],
            ],
          ),
        ),
      ],
    );

    final card = _painel([
      LayoutBuilder(
        builder: (context, constraints) {
          if (acao == null) return identificacao;

          if (constraints.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identificacao,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: acao),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: identificacao),
              const SizedBox(width: 16),
              acao,
            ],
          );
        },
      ),
    ], padding: 14);

    if (onTap == null) return card;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            card,
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(16),
                  hoverColor: _azul.withValues(alpha: 0.035),
                  splashColor: _azul.withValues(alpha: 0.06),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardAgendamento(Map<String, dynamic> retorno) {
    final momento = _momentoRetorno(retorno);
    final futuro = momento?.isAfter(DateTime.now()) ?? false;
    final observacoes = '${retorno['observacoes'] ?? ''}'.trim();

    final orientacoes = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Orientações', style: _estilo(12, peso: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(
          observacoes.isEmpty ? 'Nenhuma orientação adicional.' : observacoes,
          style: _estilo(13, cor: _secundario),
        ),
      ],
    );

    final cancelar = OutlinedButton(
      onPressed: () => _cancelarRetorno(retorno),
      style: OutlinedButton.styleFrom(
        foregroundColor: ModalTheme.danger,
        side: const BorderSide(color: ModalTheme.border),
        minimumSize: const Size(0, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: const Text('Cancelar atendimento'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 54,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: ModalTheme.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    momento == null
                        ? 'DATA'
                        : const [
                            'JAN',
                            'FEV',
                            'MAR',
                            'ABR',
                            'MAI',
                            'JUN',
                            'JUL',
                            'AGO',
                            'SET',
                            'OUT',
                            'NOV',
                            'DEZ',
                          ][momento.month - 1],
                    style: _estilo(10, cor: _azul, peso: FontWeight.w700),
                  ),
                  Text(
                    momento?.day.toString().padLeft(2, '0') ?? '--',
                    style: _estilo(24, cor: _azul, peso: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${_data(retorno['data_agendamento'])} às ${_horario(retorno)}',
                        style: _estilo(16, peso: FontWeight.w600),
                      ),
                      _selo(
                        futuro ? 'Agendado' : 'Aguardando registro',
                        futuro ? _verde : const Color(0xFF986B29),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Profissional: ${_valor(retorno['enfermeiro_nome'])}',
                    style: _estilo(13, cor: _secundario),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: ModalTheme.border),
        const SizedBox(height: 12),
        if (!futuro)
          orientacoes
        else
          MediaQuery.sizeOf(context).width < 950
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    orientacoes,
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: cancelar),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: orientacoes),
                    const SizedBox(width: 16),
                    cancelar,
                  ],
                ),
      ],
    );
  }

  Widget _proximoAtendimento() {
    if (_erroRetornos) return _erroConsulta();

    final agora = DateTime.now();

    final pendentes =
        _retornos.where((item) => item['status'] == 'agendado').toList()..sort(
          (a, b) => (_momentoRetorno(a) ?? DateTime(1900)).compareTo(
            _momentoRetorno(b) ?? DateTime(1900),
          ),
        );

    final futuros = pendentes
        .where((item) => _momentoRetorno(item)?.isAfter(agora) ?? false)
        .toList();

    final anteriores = pendentes
        .where((item) => !(_momentoRetorno(item)?.isAfter(agora) ?? false))
        .toList();

    return _painel([
      Row(
        children: [
          _icone(Icons.event_available_outlined, _azul),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _secao('Próximo atendimento'),
                const SizedBox(height: 3),
                Text(
                  futuros.isEmpty
                      ? 'Nenhum retorno agendado'
                      : 'Atendimento presencial',
                  style: _estilo(12, cor: _azul, peso: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Divider(height: 1, color: ModalTheme.border),
      const SizedBox(height: 12),
      if (futuros.isEmpty)
        Text(
          'A equipe de saúde poderá combinar um novo atendimento com você.',
          style: _estilo(13, cor: _secundario),
        ),
      for (var i = 0; i < futuros.length; i++) ...[
        if (i > 0) const Divider(color: ModalTheme.border, height: 28),
        _cardAgendamento(futuros[i]),
      ],
      if (anteriores.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          'Atendimentos aguardando registro',
          style: _estilo(13, peso: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < anteriores.length; i++) ...[
          if (i > 0) const Divider(color: ModalTheme.border, height: 28),
          _cardAgendamento(anteriores[i]),
        ],
      ],
    ]);
  }

  Widget _cardHistorico(Map<String, dynamic> retorno) {
    final status = '${retorno['status']}';
    final cadeia = _cadeiaRegistro(retorno['prontuario_registro_id']);
    final registro = cadeia.isEmpty ? null : cadeia.last;

    final cor = switch (status) {
      'realizado' => _verde,
      'cancelado' => _terra,
      'nao_compareceu' => const Color(0xFF986B29),
      _ => _azul,
    };

    final icone = switch (status) {
      'realizado' => Icons.event_available_outlined,
      'cancelado' => Icons.event_busy_outlined,
      'nao_compareceu' => Icons.person_off_outlined,
      _ => Icons.event_outlined,
    };

    const situacoes = {
      'realizado': 'Realizado',
      'cancelado': 'Cancelado',
      'nao_compareceu': 'Não compareceu',
    };

    String? descricao;

    if (status == 'cancelado') {
      final responsavel = retorno['cancelado_por_tipo'] == 'paciente'
          ? 'Cancelado por você'
          : 'Cancelado pela profissional';

      descricao =
          '$responsavel\nMotivo: ${_valor(retorno['motivo_cancelamento'])}';
    } else if (registro != null) {
      descricao = 'Situação: ${_situacao(registro)}';
    } else if (status == 'realizado') {
      descricao = 'Registro clínico indisponível.';
    }

    return _linhaAtendimento(
      icone: icone,
      cor: cor,
      titulo: '${_data(retorno['data_agendamento'])} às ${_horario(retorno)}',
      subtitulo: status == 'realizado' && registro != null
          ? 'Atendimento realizado conforme agendamento de ${_data(retorno['data_agendamento'])} às ${_horario(retorno)}, pela profissional ${_valor(registro['enfermeiro_nome'])}.'
          : _valor(retorno['enfermeiro_nome']),
      status: situacoes[status] ?? status,
      descricao: descricao,
      acao: registro == null ? null : _botaoDetalhes(registro),
      onTap: registro == null
          ? null
          : () => MeuAcompanhamentoModal.showDetalhes(context, registro),
    );
  }

  Widget _cardEspontaneo(Map<String, dynamic> registro) {
    final data = _data(registro['data_atendimento']);
    final dataRegistro = _data(registro['data_registro_original']);
    final horario = '${registro['horario_registro_original'] ?? ''}'.trim();
    final profissional = _valor(
      registro['profissional_original'] ?? registro['enfermeiro_nome'],
    );

    final descricaoRegistro = horario.isEmpty
        ? ''
        : ' Registrado em $dataRegistro às $horario.';

    return _linhaAtendimento(
      icone: Icons.assignment_outlined,
      cor: _verde,
      titulo: data,
      subtitulo:
          'Atendimento realizado sem agendamento pela profissional $profissional.$descricaoRegistro',
      status: 'Espontâneo',
      descricao: 'Situação: ${_situacao(registro)}',
      acao: _botaoDetalhes(registro),
      onTap: () => MeuAcompanhamentoModal.showDetalhes(context, registro),
    );
  }

  Widget _historico() {
    if (_erroRetornos || _erroAtendimentos) return _erroConsulta();

    final idsVinculados = <int>{};

    for (final retorno in _retornos) {
      for (final registro in _cadeiaRegistro(
        retorno['prontuario_registro_id'],
      )) {
        final id = _id(registro['id']);

        if (id != null) idsVinculados.add(id);
      }
    }

    final espontaneos = _atendimentos.where(
      (item) => !_corrigido(item) && !idsVinculados.contains(_id(item['id'])),
    );

    final historico = _retornos.where(
      (item) => const [
        'realizado',
        'cancelado',
        'nao_compareceu',
      ].contains(item['status']),
    );

    final itens = <MapEntry<DateTime, Widget>>[
      for (final retorno in historico.where(
        (item) => item['status'] != 'cancelado',
      ))
        MapEntry(
          _momentoRetorno(retorno) ?? DateTime(1900),
          _cardHistorico(retorno),
        ),
      for (final registro in espontaneos)
        MapEntry(
          DateTime.tryParse('${registro['data_atendimento']}') ??
              DateTime(1900),
          _cardEspontaneo(registro),
        ),
    ]..sort((a, b) => b.key.compareTo(a.key));

    final cancelados =
        historico
            .where((item) => item['status'] == 'cancelado')
            .map(
              (retorno) => MapEntry(
                _momentoRetorno(retorno) ?? DateTime(1900),
                _cardHistorico(retorno),
              ),
            )
            .toList()
          ..sort((a, b) => b.key.compareTo(a.key));

    itens.addAll(cancelados);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _secao('Histórico de atendimentos')),
            _selo(
              '${historico.where((item) => item['status'] != 'cancelado').length + espontaneos.length}',
              _secundario,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (itens.isEmpty)
          _vazio(
            Icons.assignment_outlined,
            'Nenhum atendimento registrado',
            'Seus atendimentos serão disponibilizados aqui.',
          ),
        for (final item in itens)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: item.value),
      ],
    );
  }

  Widget _apoioCompacto() {
    return _painel(
      [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _icone(Icons.health_and_safety_outlined, _azul),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Apoio profissional',
                    style: _estilo(16, peso: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Procure sua unidade de referência para receber orientações ou combinar um novo retorno.',
                    style: _estilo(13, cor: _secundario),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
      fundo: const Color(0xFFE1EDF6),
      borda: const Color(0xFFCADDEB),
    );
  }

  Widget _conteudo() {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(70),
        child: Center(child: CircularProgressIndicator(color: _verde)),
      );
    }

    if (_erro || _acompanhamento == null) {
      return _painel([
        Center(child: _icone(Icons.info_outline, _azul)),
        const SizedBox(height: 16),
        Text(
          _erro
              ? 'Não foi possível consultar seu acompanhamento'
              : 'Nenhum pós-tratamento ativo',
          textAlign: TextAlign.center,
          style: _estilo(18, peso: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton(
            onPressed: _erro ? _carregar : () => Navigator.pop(context),
            child: Text(_erro ? 'Tentar novamente' : 'Voltar ao início'),
          ),
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _resumo(),
                  const SizedBox(height: 24),
                  _proximoAtendimento(),
                ],
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 4, child: _resumo()),
                  const SizedBox(width: 20),
                  Expanded(flex: 6, child: _proximoAtendimento()),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        SolicitacoesPosTratamentoWidget(
          key: ValueKey(_acompanhamento!['id']),
          acompanhamentoId: int.parse('${_acompanhamento!['id']}'),
          possuiAgendamento:
              _erroRetornos ||
              _retornos.any((item) => item['status'] == 'agendado'),
          onAtualizar: _carregar,
        ),
        const SizedBox(height: 24),
        _historico(),
        const SizedBox(height: 20),
        _apoioCompacto(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final mobile = largura < 768;

    return Scaffold(
      backgroundColor: _base,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _PosTratamentoBackground()),
            ),
          ),
          Column(
            children: [
              HeaderWidget(
                title: 'DESFUMO',
                subtitle: 'Apoio ao Tabagismo',
                icon: Icons.smoke_free_outlined,
                userData: widget.userData,
                isHome: true,
                showBackButton: true,
                onBackPressed: () => Navigator.pop(context),
                onNameUpdated: widget.onNameUpdated,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1520),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              mobile ? 16 : 50,
                              mobile ? 24 : 38,
                              mobile ? 16 : 50,
                              48,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _titulo(
                                        'MINHA SAÚDE',
                                        'Meu pós-tratamento',
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Atualizar acompanhamento',
                                      onPressed: _carregando ? null : _carregar,
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        color: _azul,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _conteudo(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const FooterWidget(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PosTratamentoBackground extends CustomPainter {
  const _PosTratamentoBackground();

  void _circulos(Canvas canvas, Offset centro, double raio, Color cor) {
    final preenchimento = Paint()
      ..color = cor.withValues(alpha: 0.035)
      ..style = PaintingStyle.fill;

    final contorno = Paint()
      ..color = cor.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 4; i >= 1; i--) {
      final tamanho = raio * i / 4;

      canvas.drawCircle(centro, tamanho, preenchimento);
      canvas.drawCircle(centro, tamanho, contorno);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mobile = size.width < 768;
    final raio = mobile ? 220.0 : 420.0;

    _circulos(
      canvas,
      Offset(size.width * 0.27, -raio * 0.55),
      raio * 0.85,
      const Color(0xFF426E8C),
    );

    _circulos(
      canvas,
      Offset(size.width + raio * 0.25, size.height * 0.22),
      raio,
      const Color(0xFF426E8C),
    );

    _circulos(
      canvas,
      Offset(-raio * 0.25, size.height * 0.82),
      raio,
      const Color(0xFF5FB89A),
    );
  }

  @override
  bool shouldRepaint(covariant _PosTratamentoBackground oldDelegate) => false;
}

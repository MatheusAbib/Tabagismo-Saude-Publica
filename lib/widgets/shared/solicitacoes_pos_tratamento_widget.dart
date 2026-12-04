import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:tabagismo_app/services/agendamento_pos_tratamento_service.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/solicitacao_pos_tratamento_service.dart';
import 'package:tabagismo_app/widgets/shared/modals/modals.dart';

class SolicitacoesPosTratamentoWidget extends StatefulWidget {
  final int? acompanhamentoId;
  final bool enfermeira;
  final bool interrompido;
  final bool possuiAgendamento;
  final Future<void> Function()? onAtualizar;

  const SolicitacoesPosTratamentoWidget({
    super.key,
    this.acompanhamentoId,
    this.enfermeira = false,
    this.interrompido = false,
    this.possuiAgendamento = false,
    this.onAtualizar,
  });

  @override
  State<SolicitacoesPosTratamentoWidget> createState() =>
      _SolicitacoesPosTratamentoWidgetState();
}

class _SolicitacoesPosTratamentoWidgetState
    extends State<SolicitacoesPosTratamentoWidget> {
  final _service = SolicitacaoPosTratamentoService();
  List<Map<String, dynamic>> _itens = [];
  bool _carregando = true;
  bool _erro = false;
  bool _historico = false;

  static const _azul = Color(0xFF426E8C);
  static const _verde = Color(0xFF2F7A63);
  static const _texto = Color(0xFF333333);
  static const _borda = Color(0xFFE4E0D6);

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
    });

    try {
      final resposta = widget.enfermeira
          ? await _service.listarEnfermeira()
          : await _service.listarPaciente(widget.acompanhamentoId!);

      if (resposta['success'] != true) {
        throw Exception('Consulta indisponível.');
      }

      final lista = (resposta['solicitacoes'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _itens = lista;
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

  Future<void> _atualizar() async {
    await _carregar();
    if (!mounted) return;
    await widget.onAtualizar?.call();
  }

  String _data(dynamic valor) {
    final data = DateTime.tryParse('${valor ?? ''}');

    if (data == null) return '';

    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  String _momento(dynamic valor) {
    final data = DateTime.tryParse('${valor ?? ''}');

    if (data == null) return '';

    return '${_data(valor)} às '
        '${data.hour.toString().padLeft(2, '0')}:'
        '${data.minute.toString().padLeft(2, '0')}';
  }

  String _titulo(Map<String, dynamic> item) {
    if (item['tipo'] == 'reabertura') return 'Reabertura do acompanhamento';
    return item['tipo'] == 'encerramento'
        ? 'Encerramento do pós-tratamento'
        : 'Novo atendimento';
  }

  String _status(dynamic status) {
    return const {
          'pendente': 'Pendente',
          'atendida': 'Atendida',
          'recusada': 'Recusada',
          'cancelada': 'Cancelada',
        }[status] ??
        'Não informado';
  }

  Color _cor(dynamic status) {
    return switch (status) {
      'pendente' => const Color(0xFF986B29),
      'atendida' => _verde,
      'recusada' => ModalTheme.danger,
      _ => Colors.blueGrey,
    };
  }

  Future<void> _abrir({
    required String titulo,
    required String subtitulo,
    required IconData icone,
    required Future<Map<String, dynamic>> Function(Map<String, dynamic>)
    executar,
    bool motivoObrigatorio = true,
    bool exibirPreferencia = false,
    bool agendamento = false,
    bool encerramento = false,
    bool perigo = false,
    String labelMotivo = 'Motivo',
    String labelAcao = 'Confirmar',
    int? acompanhamentoId,
    String? dataInicial,
    String? horarioInicial,
  }) async {
    Map<String, dynamic> periodos = {};

    if (exibirPreferencia || agendamento) {
      try {
        final id = acompanhamentoId ?? widget.acompanhamentoId!;
        final service = AgendamentoPosTratamentoService();

        final resposta = widget.enfermeira
            ? await service.listarEnfermeira(id)
            : await service.listarPaciente(id);

        if (resposta['success'] != true || resposta['periodos'] is! Map) {
          throw Exception('Funcionamento indisponível.');
        }

        periodos = Map<String, dynamic>.from(resposta['periodos']);
      } catch (_) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível consultar o funcionamento da unidade.',
            ),
          ),
        );

        return;
      }
    }

    if (!mounted) return;

    final hoje = DateUtils.dateOnly(DateTime.now());

    List<Map<String, dynamic>> intervalos(DateTime dia) {
      return List<Map<String, dynamic>>.from(periodos['${dia.weekday}'] ?? []);
    }

    String funcionamentoSemanal() {
      const dias = [
        'Segunda-feira',
        'Terça-feira',
        'Quarta-feira',
        'Quinta-feira',
        'Sexta-feira',
        'Sábado',
        'Domingo',
      ];

      final grupos = <String, List<String>>{};

      for (var i = 0; i < dias.length; i++) {
        final horarios = intervalos(DateTime(2026, 1, 5 + i));

        final descricao = horarios.isEmpty
            ? 'Fechado'
            : horarios
                  .map((item) {
                    final inicio = item['inicio'];
                    final fim = item['fim'];

                    if (inicio == '00:00' && fim == '24:00') {
                      return '24 horas';
                    }

                    return '$inicio às $fim';
                  })
                  .join(' e ');

        grupos.putIfAbsent(descricao, () => []).add(dias[i]);
      }

      return grupos.entries
          .map((grupo) {
            final nomes = grupo.value;

            final diasTexto = nomes.length == 7
                ? 'Domingo a domingo'
                : nomes.length == 6 && !nomes.contains('Sábado')
                ? 'Domingo a sexta-feira'
                : nomes.length == 5 &&
                      !nomes.contains('Sábado') &&
                      !nomes.contains('Domingo')
                ? 'Segunda a sexta-feira'
                : nomes.length == 6 && !nomes.contains('Domingo')
                ? 'Segunda a sábado'
                : nomes.join(', ');

            return '$diasTexto: ${grupo.key}';
          })
          .join('\n');
    }

    List<String> horariosDisponiveis(DateTime dia) {
      final agora = DateTime.now();
      final horarios = <String>[];

      for (var minuto = 0; minuto < 1440; minuto++) {
        final hora =
            '${(minuto ~/ 60).toString().padLeft(2, '0')}:'
            '${(minuto % 60).toString().padLeft(2, '0')}';

        final momento = DateTime(
          dia.year,
          dia.month,
          dia.day,
          minuto ~/ 60,
          minuto % 60,
        );

        if (!momento.isAfter(agora)) continue;

        if (intervalos(dia).any(
          (item) =>
              hora.compareTo('${item['inicio']}') >= 0 &&
              hora.compareTo('${item['fim']}') < 0,
        )) {
          horarios.add(hora);
        }
      }

      return horarios;
    }

    bool diaDisponivel(DateTime dia) {
      return !DateUtils.dateOnly(dia).isBefore(hoje) &&
          horariosDisponiveis(dia).isNotEmpty;
    }

    final motivo = TextEditingController();
    final horario = TextEditingController(text: horarioInicial ?? '');
    DateTime? data = DateTime.tryParse(dataInicial ?? '');

    if (data != null && !diaDisponivel(data!)) {
      data = null;
    }

    if (data == null || !horariosDisponiveis(data!).contains(horario.text)) {
      horario.clear();
    }
    String classificacao = 'interrompido';
    String? erro;
    bool salvando = false;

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
              icon: icone,
              title: titulo,
              subtitle: subtitulo,
              closeEnabled: !salvando,
              iconColor: perigo ? ModalTheme.danger : _azul,
              iconBackground: perigo
                  ? ModalTheme.dangerSoft
                  : ModalTheme.primarySoft,
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (encerramento) ...[
                  DropdownButtonFormField<String>(
                    initialValue: classificacao,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Situação do acompanhamento',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'interrompido',
                        child: Text('Interrompido'),
                      ),
                      DropdownMenuItem(
                        value: 'encerrado',
                        child: Text('Encerrado'),
                      ),
                    ],
                    onChanged: salvando
                        ? null
                        : (valor) => atualizar(() => classificacao = valor!),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: motivo,
                  enabled: !salvando,
                  maxLines: 4,
                  maxLength: 2000,
                  onChanged: (_) => atualizar(() {}),
                  decoration: InputDecoration(
                    labelText: motivoObrigatorio
                        ? '$labelMotivo *'
                        : '$labelMotivo (opcional)',
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (exibirPreferencia || agendamento) ...[
                  const SizedBox(height: 12),
                  Text(
                    agendamento
                        ? 'Data e horário do atendimento'
                        : 'Preferência de data e horário (opcional)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final campoData = OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 54),
                          alignment: Alignment.centerLeft,
                          foregroundColor: _azul,
                          backgroundColor: const Color(0xFFF2F5F7),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          side: const BorderSide(color: _borda),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: salvando
                            ? null
                            : () async {
                                final largura = MediaQuery.sizeOf(
                                  context,
                                ).width;

                                final selecionado =
                                    await showCalendarDatePicker2Dialog(
                                      context: context,
                                      config:
                                          CalendarDatePicker2WithActionButtonsConfig(
                                            calendarType:
                                                CalendarDatePicker2Type.single,
                                            selectableDayPredicate:
                                                diaDisponivel,
                                            firstDate: hoje,
                                            lastDate: hoje.add(
                                              const Duration(days: 730),
                                            ),
                                            currentDate: hoje,
                                            selectedDayHighlightColor: _azul,
                                            selectedDayTextStyle:
                                                const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                            weekdayLabels: const [
                                              'Dom',
                                              'Seg',
                                              'Ter',
                                              'Qua',
                                              'Qui',
                                              'Sex',
                                              'Sáb',
                                            ],
                                            cancelButton: const Text(
                                              'Cancelar',
                                            ),
                                            okButton: const Text('Confirmar'),
                                          ),
                                      dialogSize: Size(
                                        largura < 400 ? largura - 32 : 350,
                                        450,
                                      ),
                                      value: [
                                        if (data != null &&
                                            diaDisponivel(data!))
                                          data
                                        else if (diaDisponivel(hoje))
                                          hoje,
                                      ],
                                    );

                                if (!context.mounted ||
                                    selecionado == null ||
                                    selecionado.isEmpty ||
                                    selecionado.first == null) {
                                  return;
                                }

                                atualizar(() {
                                  data = selecionado.first;
                                  horario.clear();
                                  erro = null;
                                });
                              },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          data == null ? 'Selecionar data' : _data(data),
                        ),
                      );
                      final campoHorario = DropdownButtonFormField<String>(
                        key: ValueKey(data?.toIso8601String()),
                        initialValue:
                            data != null &&
                                horariosDisponiveis(
                                  data!,
                                ).contains(horario.text)
                            ? horario.text
                            : null,
                        isExpanded: true,
                        menuMaxHeight: 280,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        borderRadius: BorderRadius.circular(12),
                        decoration: InputDecoration(
                          hintText: 'Selecionar horário',
                          hintStyle: const TextStyle(fontSize: 13),
                          prefixIcon: const Icon(
                            Icons.schedule_rounded,
                            color: _azul,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF2F5F7),
                          constraints: const BoxConstraints(minHeight: 54),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _borda),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _borda),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _borda),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _azul),
                          ),
                        ),
                        items: [
                          if (data != null)
                            ...horariosDisponiveis(data!).map(
                              (hora) => DropdownMenuItem<String>(
                                value: hora,
                                child: Text(hora),
                              ),
                            ),
                        ],
                        onChanged: salvando || data == null
                            ? null
                            : (valor) => atualizar(() {
                                horario.text = valor ?? '';
                                erro = null;
                              }),
                      );

                      final campos = [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Data',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            campoData,
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Horário',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            campoHorario,
                          ],
                        ),
                      ];

                      return constraints.maxWidth < 380
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                campos[0],
                                const SizedBox(height: 12),
                                campos[1],
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: campos[0]),
                                const SizedBox(width: 12),
                                Expanded(child: campos[1]),
                              ],
                            );
                    },
                  ),
                  ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ModalTheme.primarySoft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: _azul,
                            size: 18,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Funcionamento da unidade\n${funcionamentoSemanal()}',
                              style: const TextStyle(
                                color: _azul,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                if (erro != null)
                  Text(erro!, style: const TextStyle(color: ModalTheme.danger)),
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
                  label: salvando ? 'Salvando...' : labelAcao,
                  icon: icone,
                  variant: perigo
                      ? ModalButtonVariant.danger
                      : ModalButtonVariant.primary,
                  loading: salvando,
                  onPressed:
                      salvando ||
                          (motivoObrigatorio && motivo.text.trim().isEmpty)
                      ? null
                      : () async {
                          final hora = horario.text.trim();

                          if ((exibirPreferencia || agendamento) &&
                              ((data != null && !diaDisponivel(data!)) ||
                                  (hora.isNotEmpty &&
                                      (data == null ||
                                          !horariosDisponiveis(
                                            data!,
                                          ).contains(hora))))) {
                            atualizar(() {
                              erro =
                                  'Selecione uma data e um horário dentro do funcionamento da unidade.';
                            });
                            return;
                          }

                          if ((agendamento && (data == null || hora.isEmpty)) ||
                              (hora.isNotEmpty &&
                                  !RegExp(
                                    r'^([01]\d|2[0-3]):[0-5]\d$',
                                  ).hasMatch(hora))) {
                            atualizar(() {
                              erro = 'Informe uma data e horário válidos.';
                            });
                            return;
                          }

                          atualizar(() {
                            salvando = true;
                            erro = null;
                          });

                          try {
                            final resposta = await executar({
                              'motivo': motivo.text.trim(),
                              'data': data?.toIso8601String().split('T').first,
                              'horario': hora.isEmpty ? null : hora,
                              'classificacao': classificacao,
                            });

                            if (resposta['success'] != true) {
                              throw Exception(
                                resposta['error'] ??
                                    'Não foi possível concluir.',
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
    horario.dispose();

    if (resultado == true && mounted) {
      await _atualizar();
    }
  }

  Future<void> _solicitar(String tipo) {
    final encerramento = tipo == 'encerramento';
    if (tipo == 'reabertura') {
      return _abrir(
        titulo: 'Solicitar reabertura',
        subtitulo: 'Informe o motivo para retomar o acompanhamento.',
        icone: Icons.restart_alt,
        labelAcao: 'Enviar solicitação',
        executar: (dados) => _service.criar(widget.acompanhamentoId!, {
          'tipo': tipo,
          'motivo': dados['motivo'],
        }),
      );
    }

    return _abrir(
      titulo: encerramento ? 'Solicitar encerramento' : 'Solicitar atendimento',
      subtitulo: encerramento
          ? 'A equipe avaliará sua solicitação antes de finalizar o acompanhamento.'
          : 'A equipe entrará em contato para definir seu retorno.',
      icone: encerramento
          ? Icons.assignment_return_outlined
          : Icons.calendar_month_outlined,
      perigo: encerramento,
      exibirPreferencia: !encerramento,
      labelAcao: 'Enviar solicitação',
      executar: (dados) => _service.criar(widget.acompanhamentoId!, {
        'tipo': tipo,
        'motivo': dados['motivo'],
        'data_preferencial': dados['data'],
        'horario_preferencial': dados['horario'],
      }),
    );
  }

  Future<void> _resolver(Map<String, dynamic> item, bool atender) {
    final encerramento = item['tipo'] == 'encerramento';
    final id = int.parse('${item['id']}');
    if (item['tipo'] == 'reabertura') {
      return _abrir(
        titulo: atender ? 'Aprovar reabertura' : 'Recusar reabertura',
        subtitulo: '${item['paciente_nome']}',
        icone: Icons.restart_alt,
        motivoObrigatorio: !atender,
        labelAcao: atender ? 'Aprovar' : 'Recusar',
        executar: (dados) => _service.resolver(id, {
          'decisao': atender ? 'atendida' : 'recusada',
          'justificativa': dados['motivo'],
        }),
      );
    }

    return _abrir(
      titulo: !atender
          ? 'Recusar solicitação'
          : encerramento
          ? 'Finalizar acompanhamento'
          : 'Agendar atendimento',
      subtitulo: '${item['paciente_nome']}',
      icone: !atender
          ? Icons.cancel_outlined
          : encerramento
          ? Icons.assignment_turned_in_outlined
          : Icons.calendar_month_outlined,
      perigo: !atender || encerramento,
      motivoObrigatorio: !atender || encerramento,
      agendamento: atender && !encerramento,
      encerramento: atender && encerramento,
      acompanhamentoId: int.parse('${item['acompanhamento_id']}'),
      dataInicial: item['data_preferencial']?.toString(),
      horarioInicial: item['horario_preferencial']?.toString(),
      labelMotivo: atender && !encerramento ? 'Orientações' : 'Justificativa',
      labelAcao: !atender
          ? 'Recusar'
          : encerramento
          ? 'Finalizar'
          : 'Agendar',
      executar: (dados) => _service.resolver(id, {
        'decisao': atender ? 'atendida' : 'recusada',
        'justificativa': dados['motivo'],
        'observacoes': dados['motivo'],
        'data_agendamento': dados['data'],
        'horario': dados['horario'],
        'status_encerramento': dados['classificacao'],
      }),
    );
  }

  Future<void> _cancelar(Map<String, dynamic> item) async {
    final confirmar = await AppModal.show<bool>(
      context,
      barrierDismissible: true,
      builder: (modalContext) => AppModal(
        maxWidth: 440,
        header: const ModalHeader(
          icon: Icons.cancel_outlined,
          title: 'Cancelar solicitação',
          subtitle: 'Deseja retirar esta solicitação?',
        ),
        body: const Text('Seu pós-tratamento permanecerá ativo.'),
        footer: ModalFooter(
          actions: [
            ModalActionButton(
              label: 'Voltar',
              variant: ModalButtonVariant.secondary,
              onPressed: () => Navigator.of(modalContext).pop(false),
            ),
            ModalActionButton(
              label: 'Cancelar solicitação',
              icon: Icons.cancel_outlined,
              variant: ModalButtonVariant.danger,
              onPressed: () => Navigator.of(modalContext).pop(true),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _carregando = true);

    try {
      final resposta = await _service.cancelar(int.parse('${item['id']}'));

      if (resposta['success'] != true) {
        throw Exception(resposta['error'] ?? 'Falha no cancelamento.');
      }

      await _atualizar();
    } catch (e) {
      if (!mounted) return;

      setState(() => _carregando = false);

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _informacaoSolicitacao({
    required IconData icone,
    required String titulo,
    required String valor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5F7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icone, color: _azul, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Color(0xFF667078),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  valor,
                  style: const TextStyle(
                    color: _texto,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> item) {
    final pendente = item['status'] == 'pendente';
    final encerramento = item['tipo'] == 'encerramento';
    final cor = _cor(item['status']);
    final corTipo = encerramento ? ModalTheme.danger : _azul;

    final data = _data(item['data_preferencial']);
    final hora = '${item['horario_preferencial'] ?? ''}';

    final botao = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
    );

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: corTipo.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  encerramento
                      ? Icons.assignment_return_outlined
                      : Icons.calendar_month_outlined,
                  color: corTipo,
                  size: 23,
                ),
              ),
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
                        Text(
                          _titulo(item),
                          style: const TextStyle(
                            color: _texto,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: cor.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            _status(item['status']),
                            style: TextStyle(
                              color: cor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Solicitado em ${_momento(item['created_at'])}',
                      style: const TextStyle(
                        color: Color(0xFF667078),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _borda),
          const SizedBox(height: 16),
          if (widget.enfermeira) ...[
            _informacaoSolicitacao(
              icone: Icons.person_outline_rounded,
              titulo: 'Paciente',
              valor: '${item['paciente_nome'] ?? 'Não informado'}',
            ),
            const SizedBox(height: 12),
          ],
          if (item['tipo'] == 'novo_atendimento') ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final campoData = _informacaoSolicitacao(
                  icone: Icons.calendar_today_outlined,
                  titulo: 'Data preferencial',
                  valor: data.isEmpty ? 'Sem preferência' : data,
                );

                final campoHora = _informacaoSolicitacao(
                  icone: Icons.schedule_rounded,
                  titulo: 'Horário preferencial',
                  valor: hora.isEmpty ? 'Sem preferência' : hora,
                );

                if (constraints.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      campoData,
                      const SizedBox(height: 10),
                      campoHora,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: campoData),
                    const SizedBox(width: 12),
                    Expanded(child: campoHora),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'Motivo da solicitação',
            style: TextStyle(
              color: _texto,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${item['motivo'] ?? 'Não informado'}',
            style: const TextStyle(
              color: Color(0xFF667078),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (!pendente &&
              (item['enfermeiro_nome'] != null ||
                  item['data_resolucao'] != null ||
                  item['justificativa_resolucao'] != null)) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F5F7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resolução da solicitação',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _texto,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (item['enfermeiro_nome'] != null)
                    Text('Profissional: ${item['enfermeiro_nome']}'),
                  if (item['data_resolucao'] != null)
                    Text('Resolvido em ${_momento(item['data_resolucao'])}'),
                  if (item['justificativa_resolucao'] != null) ...[
                    const SizedBox(height: 6),
                    Text('Justificativa: ${item['justificativa_resolucao']}'),
                  ],
                ],
              ),
            ),
          ],
          if (pendente) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: _borda),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final acoes = Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (widget.enfermeira) ...[
                      OutlinedButton.icon(
                        onPressed: () => _resolver(item, false),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text('Recusar'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ModalTheme.danger,
                          minimumSize: const Size(0, 42),
                          shape: botao,
                          side: BorderSide(
                            color: ModalTheme.danger.withValues(alpha: .35),
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _resolver(item, true),
                        icon: Icon(
                          encerramento
                              ? Icons.assignment_turned_in_outlined
                              : Icons.event_available_outlined,
                          size: 18,
                        ),
                        label: Text(
                          item['tipo'] == 'reabertura'
                              ? 'Aprovar reabertura'
                              : encerramento
                              ? 'Finalizar acompanhamento'
                              : 'Agendar atendimento',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _verde,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 42),
                          shape: botao,
                        ),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: () => _cancelar(item),
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Cancelar solicitação'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ModalTheme.danger,
                          minimumSize: const Size(0, 42),
                          shape: botao,
                          side: BorderSide(
                            color: ModalTheme.danger.withValues(alpha: .35),
                          ),
                        ),
                      ),
                  ],
                );

                final aviso = Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: Color(0xFF986B29),
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        widget.enfermeira
                            ? 'Aguardando avaliação'
                            : 'Aguardando avaliação da equipe',
                        style: const TextStyle(
                          color: Color(0xFF986B29),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                );

                if (constraints.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [aviso, const SizedBox(height: 12), acoes],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: aviso),
                    const SizedBox(width: 16),
                    acoes,
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _estadoVazio() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5F7),
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: ModalTheme.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.assignment_turned_in_outlined,
              color: _azul,
              size: 25,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nenhuma solicitação pendente',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _texto,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            widget.enfermeira
                ? 'Não há solicitações de pacientes aguardando avaliação.'
                : 'Você não possui solicitações aguardando avaliação da equipe.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF667078),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardAcao({
    required IconData icone,
    required String titulo,
    required String descricao,
    required String rotulo,
    required Color cor,
    required VoidCallback onPressed,
    bool destaque = false,
  }) {
    final estilo = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icone, color: cor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: _texto,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Text(
              descricao,
              style: const TextStyle(
                color: Color(0xFF667078),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (destaque)
            FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icone, size: 18),
              label: Text(rotulo),
              style: estilo.copyWith(
                backgroundColor: WidgetStatePropertyAll(cor),
                foregroundColor: const WidgetStatePropertyAll(Colors.white),
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icone, size: 18),
              label: Text(rotulo),
              style: estilo.copyWith(
                foregroundColor: WidgetStatePropertyAll(cor),
                side: WidgetStatePropertyAll(
                  BorderSide(color: cor.withValues(alpha: .45)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _acoesPaciente() {
    if (widget.interrompido) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _borda),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.restart_alt_rounded, color: _azul, size: 26),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Retomar acompanhamento',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _texto,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Solicite à equipe a retomada do seu pós-tratamento.',
              style: TextStyle(color: Color(0xFF667078), fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _solicitar('reabertura'),
              icon: const Icon(Icons.restart_alt_rounded, size: 20),
              label: const Text('Solicitar reabertura'),
              style: FilledButton.styleFrom(
                backgroundColor: _azul,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final cards = <Widget>[
      if (!widget.possuiAgendamento)
        _cardAcao(
          icone: Icons.calendar_month_outlined,
          titulo: 'Novo atendimento',
          descricao:
              'Solicite um novo retorno à equipe responsável pelo seu acompanhamento.',
          rotulo: 'Solicitar atendimento',
          cor: _verde,
          destaque: true,
          onPressed: () => _solicitar('novo_atendimento'),
        ),
      _cardAcao(
        icone: Icons.assignment_return_outlined,
        titulo: 'Encerramento',
        descricao: 'Solicite à equipe a finalização do seu pós-tratamento.',
        rotulo: 'Solicitar encerramento',
        cor: ModalTheme.danger,
        onPressed: () => _solicitar('encerramento'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620 || cards.length == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                IntrinsicHeight(child: cards[i]),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 14),
              Expanded(child: cards[1]),
            ],
          ),
        );
      },
    );
  }

  Widget _painelHistorico(List<Map<String, dynamic>> anteriores) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: const Color(0xFFF2F5F7),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _historico = !_historico),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ModalTheme.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.history_rounded, color: _azul),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Histórico de solicitações',
                            style: TextStyle(
                              color: _texto,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${anteriores.length} ${anteriores.length == 1 ? 'solicitação anterior' : 'solicitações anteriores'}',
                            style: const TextStyle(
                              color: Color(0xFF667078),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _historico ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _azul,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_historico)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: anteriores.map(_card).toList(),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendentes = _itens
        .where((item) => item['status'] == 'pendente')
        .toList();

    final anteriores = _itens
        .where((item) => item['status'] != 'pendente')
        .toList();

    final corContador = pendentes.isEmpty ? _azul : const Color(0xFF986B29);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: ModalTheme.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: _azul,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.enfermeira
                          ? 'Solicitações de pós-tratamento'
                          : 'Minhas solicitações',
                      style: const TextStyle(
                        fontSize: 19,
                        color: _texto,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.enfermeira
                          ? 'Gerencie os pedidos dos pacientes da unidade.'
                          : 'Acompanhe seus pedidos de pós-tratamento.',
                      style: const TextStyle(
                        color: Color(0xFF667078),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (widget.interrompido)
                ModalIconButton.close(
                  onPressed: () => Navigator.of(context).pop(),
                )
              else
                IconButton(
                  tooltip: 'Atualizar solicitações',
                  onPressed: _carregando ? null : _carregar,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  color: _azul,
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _borda),
          const SizedBox(height: 16),
          if (_carregando)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: _azul)),
            )
          else if (_erro)
            Center(
              child: TextButton.icon(
                onPressed: _carregar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text(
                  'Não foi possível consultar. Tentar novamente.',
                ),
              ),
            )
          else ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Solicitações pendentes',
                    style: TextStyle(
                      color: _texto,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: corContador.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${pendentes.length} ${pendentes.length == 1 ? 'pendente' : 'pendentes'}',
                    style: TextStyle(
                      color: corContador,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (pendentes.isEmpty) _estadoVazio() else ...pendentes.map(_card),
            if (!widget.enfermeira && pendentes.isEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'O que deseja solicitar?',
                style: TextStyle(
                  color: _texto,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _acoesPaciente(),
            ],
            if (!widget.enfermeira && anteriores.isNotEmpty) ...[
              const SizedBox(height: 20),
              _painelHistorico(anteriores),
            ],
          ],
        ],
      ),
    );
  }
}

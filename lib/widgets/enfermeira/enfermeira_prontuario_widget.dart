import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:tabagismo_app/services/agendamento_pos_tratamento_service.dart';
import 'package:tabagismo_app/widgets/shared/modals/modals.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tabagismo_app/services/prontuario_service.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

const _azul = Color(0xFF426E8C);
const _verde = Color(0xFF2F7A63);
const _borda = Color(0xFFE4E0D6);
const _fundo = Color(0xFFFFFDF9);
const _suave = Color(0xFFF7F8FA);
const _texto = Color(0xFF333333);
const _secundario = Color(0xFF667078);

const _tipos = {
  'avaliacao_inicial': 'Avaliação inicial',
  'acompanhamento': 'Acompanhamento',
  'atendimento_individual': 'Atendimento individual',
  'encerramento': 'Encerramento',
  'pos_tratamento': 'Pós-tratamento',
};

const _situacoes = {
  'fumando': 'Fumando',
  'reduzindo': 'Reduzindo o consumo',
  'sem_fumar': 'Sem fumar',
  'recaida': 'Recaída',
  'nao_informado': 'Não informado',
};

int? _inteiro(dynamic valor) => int.tryParse('$valor');

String _valor(dynamic valor) {
  final texto = valor?.toString().trim() ?? '';
  return texto.isEmpty ? 'Não informado' : texto;
}

String _data(dynamic valor) {
  final data = DateTime.tryParse('${valor ?? ''}');
  if (data == null) return 'Não informado';
  return '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';
}

String _iso(DateTime data) {
  return '${data.year}-${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';
}

Color _corSituacao(dynamic valor) {
  switch (valor) {
    case 'sem_fumar':
      return _verde;
    case 'reduzindo':
      return const Color(0xFF986B29);
    case 'fumando':
    case 'recaida':
      return const Color(0xFFB85D53);
    default:
      return _azul;
  }
}

ButtonStyle _botao(Color cor) => FilledButton.styleFrom(
  backgroundColor: cor,
  foregroundColor: Colors.white,
  elevation: 0,
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  textStyle: const TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w600,
  ),
);

class EnfermeiraProntuarioWidget extends StatefulWidget {
  final int usuarioId;

  const EnfermeiraProntuarioWidget({super.key, required this.usuarioId});

  @override
  State<EnfermeiraProntuarioWidget> createState() =>
      _EnfermeiraProntuarioWidgetState();
}

class _EnfermeiraProntuarioWidgetState
    extends State<EnfermeiraProntuarioWidget> {
  final _service = ProntuarioService();

  bool _loading = true;
  String? _erro;

  List<Map<String, dynamic>> _registros = [];
  List<Map<String, dynamic>> _matriculas = [];
  List<Map<String, dynamic>> _acompanhamentos = [];

  List<Map<String, dynamic>> get _vinculosAtivos {
    return _acompanhamentos.where((item) {
      final status = item['status'];

      if ((_inteiro(item['id']) ?? 0) <= 0 ||
          item['data_encerramento'] != null) {
        return false;
      }

      if (status == 'pos_tratamento') return true;

      return status == 'em_tratamento' &&
          (_inteiro(item['matricula_id']) ?? 0) > 0 &&
          _matriculas.any(
            (matricula) =>
                _inteiro(matricula['id']) == _inteiro(item['matricula_id']),
          );
    }).toList();
  }

  bool get _podeRegistrar => _vinculosAtivos.length == 1;

  String get _mensagemBloqueio {
    if (_vinculosAtivos.length > 1) {
      return 'Existem múltiplos vínculos ativos. A situação assistencial precisa ser regularizada antes de registrar um atendimento.';
    }

    return 'Não existe um vínculo assistencial ativo e válido para novos atendimentos nesta unidade.';
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _erro = null;
    });

    try {
      final resposta = await _service.listar(widget.usuarioId);

      if (resposta['success'] != true) {
        throw Exception('Não foi possível consultar o prontuário.');
      }

      final registros = List<Map<String, dynamic>>.from(
        resposta['registros'] ?? [],
      );

      final matriculas = List<Map<String, dynamic>>.from(
        resposta['matriculas'] ?? [],
      );

      if (!mounted) return;

      setState(() {
        _registros = registros;
        _matriculas = matriculas;
        _acompanhamentos = List<Map<String, dynamic>>.from(
          resposta['acompanhamentos'] ?? [],
        );
        _loading = false;
      });
    } catch (erro) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível concluir a operação.';
        _loading = false;
      });
    }
  }

  final _retornosService = AgendamentoPosTratamentoService();

  Future<void> _gerenciarRetorno(
    int acompanhamentoId, {
    Map<String, dynamic>? retorno,
    bool cancelar = false,
  }) async {
    Map<String, dynamic> periodos = {};

    if (!cancelar) {
      try {
        final resposta = await _retornosService.listarEnfermeira(
          acompanhamentoId,
        );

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

    List<Map<String, dynamic>> intervalos(DateTime data) {
      return List<Map<String, dynamic>>.from(periodos['${data.weekday}'] ?? []);
    }

    bool diaDisponivel(DateTime data) {
      return intervalos(data).isNotEmpty;
    }

    bool horarioDisponivel(DateTime data, String hora) {
      return intervalos(data).any(
        (item) =>
            hora.compareTo('${item['inicio']}') >= 0 &&
            hora.compareTo('${item['fim']}') < 0,
      );
    }

    String descricaoFuncionamento(DateTime data) {
      return intervalos(data)
          .map((item) {
            final inicio = '${item['inicio']}';
            final fim = '${item['fim']}';

            if (inicio == '00:00' && fim == '24:00') {
              return '24 horas';
            }

            return '$inicio às $fim';
          })
          .join(' e ');
    }

    final motivo = TextEditingController();
    final horario = TextEditingController();
    final observacoes = TextEditingController(
      text: retorno?['observacoes']?.toString() ?? '',
    );

    DateTime? dia;
    bool salvando = false;
    String? erro;

    final resultado = await AppModal.show<bool>(
      context,
      barrierDismissible: false,
      builder: (modalContext) => StatefulBuilder(
        builder: (context, atualizar) {
          final titulo = cancelar
              ? 'Cancelar retorno'
              : retorno == null
              ? 'Agendar retorno'
              : 'Reagendar retorno';

          final horaValida = RegExp(
            r'^([01]\d|2[0-3]):[0-5]\d$',
          ).hasMatch(horario.text);

          final momento = dia != null && horaValida
              ? DateTime.tryParse('${_iso(dia!)}T${horario.text}:00')
              : null;

          final dentroDoFuncionamento =
              dia != null &&
              horaValida &&
              horarioDisponivel(dia!, horario.text);

          final valido = cancelar
              ? motivo.text.trim().isNotEmpty
              : momento != null &&
                    momento.isAfter(DateTime.now()) &&
                    dentroDoFuncionamento;

          InputDecoration campo(
            String label,
            IconData icon, {
            String? hint,
            String? mensagem,
          }) {
            return InputDecoration(
              labelText: label,
              hintText: hint,
              errorText: mensagem,
              prefixIcon: Icon(icon, color: _azul, size: 20),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _borda),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _borda),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _azul),
              ),
            );
          }

          return PopScope(
            canPop: !salvando,
            child: AppModal(
              maxWidth: 520,
              header: ModalHeader(
                icon: cancelar
                    ? Icons.event_busy_outlined
                    : Icons.calendar_month_outlined,
                title: titulo,
                subtitle: 'Acompanhamento pós-tratamento',
                closeEnabled: !salvando,
                iconColor: cancelar ? ModalTheme.danger : _azul,
                iconBackground: cancelar
                    ? ModalTheme.dangerSoft
                    : ModalTheme.primarySoft,
              ),
              body: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cancelar)
                    TextField(
                      controller: motivo,
                      enabled: !salvando,
                      maxLines: 4,
                      maxLength: 2000,
                      onChanged: (_) => atualizar(() => erro = null),
                      decoration: campo(
                        'Justificativa do cancelamento',
                        Icons.notes_outlined,
                      ),
                    )
                  else ...[
                    OutlinedButton.icon(
                      onPressed: salvando
                          ? null
                          : () async {
                              final hoje = DateUtils.dateOnly(DateTime.now());
                              final largura = MediaQuery.sizeOf(context).width;

                              final selecionado =
                                  await showCalendarDatePicker2Dialog(
                                    context: context,
                                    config:
                                        CalendarDatePicker2WithActionButtonsConfig(
                                          calendarType:
                                              CalendarDatePicker2Type.single,
                                          selectableDayPredicate: diaDisponivel,
                                          firstDate: hoje,
                                          lastDate: hoje.add(
                                            const Duration(days: 730),
                                          ),
                                          currentDate: hoje,
                                          selectedDayHighlightColor: _azul,
                                          selectedDayTextStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          cancelButton: const Text('Cancelar'),
                                          okButton: const Text('Confirmar'),
                                        ),
                                    dialogSize: Size(
                                      largura < 400 ? largura - 32 : 350,
                                      450,
                                    ),
                                    value: [
                                      if (dia != null && diaDisponivel(dia!))
                                        dia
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
                                dia = selecionado.first;
                                erro = null;
                              });
                            },
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        dia == null
                            ? 'Selecionar data do retorno'
                            : _data(_iso(dia!)),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        foregroundColor: _azul,
                        side: const BorderSide(color: _borda),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: horario,
                      enabled: !salvando,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        TextInputFormatter.withFunction((anterior, novo) {
                          var digitos = novo.text.replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );

                          if (digitos.length > 4) {
                            return anterior;
                          }

                          if (digitos.length > 2) {
                            digitos =
                                '${digitos.substring(0, 2)}:${digitos.substring(2)}';
                          }

                          return TextEditingValue(
                            text: digitos,
                            selection: TextSelection.collapsed(
                              offset: digitos.length,
                            ),
                          );
                        }),
                      ],
                      onChanged: (_) => atualizar(() => erro = null),
                      decoration: campo(
                        'Horário do retorno',
                        Icons.schedule_outlined,
                        hint: 'HH:mm',
                        mensagem: horario.text.length == 5 && !horaValida
                            ? 'Informe um horário válido.'
                            : null,
                      ),
                    ),
                    if (dia != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Funcionamento: ${descricaoFuncionamento(dia!)}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: _secundario,
                        ),
                      ),
                    ],
                    if (dia != null && horaValida && !dentroDoFuncionamento)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Horário fora do funcionamento da unidade.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: ModalTheme.danger,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (momento != null && !momento.isAfter(DateTime.now()))
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Selecione uma data e um horário futuros.',
                          style: TextStyle(
                            color: ModalTheme.danger,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: observacoes,
                      enabled: !salvando,
                      maxLines: 3,
                      maxLength: 2000,
                      decoration: campo(
                        'Orientações (opcional)',
                        Icons.notes_outlined,
                      ),
                    ),
                  ],
                  if (erro != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ModalTheme.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        erro!,
                        style: const TextStyle(
                          color: ModalTheme.danger,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              footer: ModalFooter(
                actions: [
                  ModalActionButton(
                    label: cancelar ? 'Voltar' : 'Cancelar',
                    icon: null,
                    variant: ModalButtonVariant.secondary,
                    onPressed: salvando
                        ? null
                        : () => Navigator.pop(modalContext),
                  ),
                  ModalActionButton(
                    label: salvando
                        ? 'Salvando...'
                        : cancelar
                        ? 'Confirmar cancelamento'
                        : retorno == null
                        ? 'Agendar retorno'
                        : 'Salvar reagendamento',
                    icon: cancelar
                        ? Icons.event_busy_outlined
                        : Icons.save_outlined,
                    variant: cancelar
                        ? ModalButtonVariant.danger
                        : ModalButtonVariant.success,
                    loading: salvando,
                    onPressed: !valido || salvando
                        ? null
                        : () async {
                            atualizar(() {
                              salvando = true;
                              erro = null;
                            });

                            try {
                              Map<String, dynamic> resposta;

                              if (cancelar) {
                                resposta = await _retornosService
                                    .cancelarEnfermeira(
                                      _inteiro(retorno!['id'])!,
                                      motivo.text.trim(),
                                    );
                              } else {
                                resposta = retorno == null
                                    ? await _retornosService.criar(
                                        acompanhamentoId: acompanhamentoId,
                                        data: _iso(dia!),
                                        horario: horario.text,
                                        observacoes: observacoes.text.trim(),
                                      )
                                    : await _retornosService.reagendar(
                                        id: _inteiro(retorno['id'])!,
                                        data: _iso(dia!),
                                        horario: horario.text,
                                        observacoes: observacoes.text.trim(),
                                      );
                              }

                              if (resposta['success'] != true) {
                                throw Exception(
                                  resposta['error'] ??
                                      'Não foi possível salvar.',
                                );
                              }

                              if (modalContext.mounted) {
                                Navigator.pop(modalContext, true);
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
          );
        },
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 350));

    motivo.dispose();
    horario.dispose();
    observacoes.dispose();

    if (resultado == true && mounted) {
      await _carregar();
    }
  }

  Future<void> _registrarAusencia(int id) async {
    final confirmar = await AppModal.show<bool>(
      context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Registrar não comparecimento'),
        content: const Text(
          'Confirma que o paciente não compareceu ao atendimento agendado?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    try {
      final resposta = await _retornosService.registrarFalta(id);

      if (resposta['success'] != true) {
        throw Exception(resposta['error'] ?? 'Não foi possível registrar.');
      }

      await _carregar();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  DateTime _momentoRetorno(Map<String, dynamic> retorno) {
    return DateTime.tryParse(
          '${retorno['data_agendamento']}T${retorno['horario']}:00',
        ) ??
        DateTime(1900);
  }

  List<Map<String, dynamic>> _cadeiaRegistro(dynamic registroId) {
    final cadeia = <Map<String, dynamic>>[];
    final visitados = <int>{};
    var id = _inteiro(registroId);

    while (id != null && visitados.add(id)) {
      final encontrados = _registros
          .where((item) => _inteiro(item['id']) == id)
          .toList();

      if (encontrados.isEmpty) break;

      cadeia.add(encontrados.first);

      final correcoes =
          _registros
              .where((item) => _inteiro(item['registro_anterior_id']) == id)
              .toList()
            ..sort(
              (a, b) =>
                  (_inteiro(b['id']) ?? 0).compareTo(_inteiro(a['id']) ?? 0),
            );

      id = correcoes.isEmpty ? null : _inteiro(correcoes.first['id']);
    }

    return cadeia;
  }

  Widget _linhaAtendimento({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String subtitulo,
    required String status,
    String? descricao,
    String? complemento,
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
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _texto,
                    ),
                  ),
                  _selo(status, cor),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitulo,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: _secundario,
                ),
              ),
              if (descricao != null && descricao.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  descricao,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.5,
                    color: _secundario,
                  ),
                ),
              ],
              if (complemento != null && complemento.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  complemento,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.5,
                    color: _secundario,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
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
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: identificacao),
                  const SizedBox(width: 16),
                  acao,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _acaoAtendimento(Map<String, dynamic> registro) {
    return OutlinedButton.icon(
      onPressed: () => _abrirDetalhes(registro),
      icon: const Icon(Icons.visibility_outlined, size: 17),
      label: const Text('Ver atendimento'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _azul,
        side: const BorderSide(color: _borda),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }

  Widget _cardRetorno(
    Map<String, dynamic> retorno,
    bool ativo,
    int acompanhamentoId,
  ) {
    final status = '${retorno['status']}';
    final id = _inteiro(retorno['id'])!;
    final passou = !_momentoRetorno(retorno).isAfter(DateTime.now());

    final cadeia = _cadeiaRegistro(retorno['prontuario_registro_id']);
    final registro = cadeia.isEmpty ? null : cadeia.last;

    const situacoes = {
      'agendado': 'Agendado',
      'realizado': 'Realizado',
      'cancelado': 'Cancelado',
      'nao_compareceu': 'Não compareceu',
    };

    final cor = switch (status) {
      'realizado' => _verde,
      'cancelado' => const Color(0xFFB85D53),
      'nao_compareceu' => const Color(0xFF986B29),
      _ => _azul,
    };

    final icone = switch (status) {
      'realizado' => Icons.event_available_outlined,
      'cancelado' => Icons.event_busy_outlined,
      'nao_compareceu' => Icons.person_off_outlined,
      _ => Icons.event_outlined,
    };

    Widget? acao;

    if (ativo && status == 'agendado') {
      acao = PopupMenuButton<String>(
        tooltip: 'Opções do agendamento',
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _borda),
        ),
        icon: const Icon(Icons.more_horiz_rounded, color: _azul),
        onSelected: (opcao) async {
          switch (opcao) {
            case 'reagendar':
              await _gerenciarRetorno(acompanhamentoId, retorno: retorno);
              break;
            case 'cancelar':
              await _gerenciarRetorno(
                acompanhamentoId,
                retorno: retorno,
                cancelar: true,
              );
              break;
            case 'ausencia':
              await _registrarAusencia(id);
              break;
            case 'registrar':
              await _abrirFormulario(agendamento: retorno);
              break;
          }
        },
        itemBuilder: (_) => [
          if (passou)
            const PopupMenuItem(
              value: 'registrar',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.assignment_add, color: _verde),
                title: Text('Registrar atendimento'),
              ),
            ),
          const PopupMenuItem(
            value: 'reagendar',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.edit_calendar_outlined, color: _azul),
              title: Text('Reagendar'),
            ),
          ),
          if (passou)
            const PopupMenuItem(
              value: 'ausencia',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.person_off_outlined),
                title: Text('Não compareceu'),
              ),
            ),
          const PopupMenuItem(
            value: 'cancelar',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.event_busy_outlined,
                color: ModalTheme.danger,
              ),
              title: Text(
                'Cancelar agendamento',
                style: TextStyle(color: ModalTheme.danger),
              ),
            ),
          ),
        ],
      );
    } else if (status == 'realizado' && registro != null) {
      acao = _acaoAtendimento(registro);
    }

    String? complemento;

    if (status == 'cancelado') {
      final responsavel = retorno['cancelado_por_tipo'] == 'paciente'
          ? 'Paciente'
          : 'Profissional';

      complemento =
          'Cancelado por: ${_valor(retorno['cancelado_por_nome'])} ($responsavel)\n'
          'Motivo: ${_valor(retorno['motivo_cancelamento'])}';
    } else if (status == 'realizado') {
      complemento = registro == null
          ? 'Registro clínico indisponível.'
          : _situacoes[registro['situacao_tabagismo']];

      if (registro?['cigarros_por_dia'] != null) {
        complemento =
            '${complemento ?? ''} · ${registro!['cigarros_por_dia']} cigarros/dia';
      }
    }

    return _linhaAtendimento(
      icone: icone,
      cor: cor,
      titulo: '${_data(retorno['data_agendamento'])} às ${retorno['horario']}',
      subtitulo: _valor(retorno['enfermeiro_nome']),
      status: situacoes[status] ?? status,
      descricao: registro != null
          ? registro['observacoes']?.toString()
          : retorno['observacoes']?.toString(),
      complemento: complemento,
      acao: acao,
      onTap: status == 'realizado' && registro != null
          ? () => _abrirDetalhes(registro)
          : null,
    );
  }

  Widget _cardEspontaneo(Map<String, dynamic> registro) {
    final situacao =
        _situacoes[registro['situacao_tabagismo']] ?? 'Não informado';

    final consumo = registro['cigarros_por_dia'];

    return _linhaAtendimento(
      icone: Icons.assignment_outlined,
      cor: _verde,
      titulo: _data(registro['data_atendimento']),
      subtitulo: _valor(registro['enfermeiro_nome']),
      status: 'Espontâneo',
      descricao: registro['observacoes']?.toString(),
      complemento: consumo == null
          ? situacao
          : '$situacao · $consumo cigarros/dia',
      acao: _acaoAtendimento(registro),
      onTap: () => _abrirDetalhes(registro),
    );
  }

  Widget _tituloAtendimentos(String titulo, int quantidade) {
    return Row(
      children: [
        Flexible(
          child: Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _texto,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _selo('$quantidade', _secundario),
      ],
    );
  }

  Widget _vazioAtendimentos(String mensagem) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _suave,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        mensagem,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: _secundario,
        ),
      ),
    );
  }

  Widget _painelRetornos() {
    final vinculos = _acompanhamentos
        .where(
          (item) =>
              _inteiro(item['id']) != null &&
              (item['status'] == 'pos_tratamento' ||
                  item['data_inicio_pos_tratamento'] != null),
        )
        .toList();

    if (vinculos.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Atendimentos presenciais',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: _texto,
          ),
        ),
        const SizedBox(height: 16),
        for (final vinculo in vinculos) _listaRetornos(vinculo),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _listaRetornos(Map<String, dynamic> vinculo) {
    final id = _inteiro(vinculo['id'])!;

    final ativo =
        _podeRegistrar &&
        vinculo['status'] == 'pos_tratamento' &&
        vinculo['data_encerramento'] == null;

    return FutureBuilder<Map<String, dynamic>>(
      future: _retornosService.listarEnfermeira(id),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(color: _azul)),
          );
        }

        if (snapshot.hasError || snapshot.data?['success'] != true) {
          return TextButton.icon(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh),
            label: const Text(
              'Não foi possível carregar os atendimentos. Tentar novamente',
            ),
          );
        }

        final retornos = List<Map<String, dynamic>>.from(
          snapshot.data?['agendamentos'] ?? [],
        );

        final pendentes =
            retornos.where((item) => item['status'] == 'agendado').toList()
              ..sort(
                (a, b) => _momentoRetorno(a).compareTo(_momentoRetorno(b)),
              );

        final historico = retornos
            .where(
              (item) =>
                  item['status'] != 'agendado' &&
                  item['status'] != 'reagendado',
            )
            .toList();

        final idsVinculados = <int>{};

        for (final retorno in retornos) {
          final cadeia = _cadeiaRegistro(retorno['prontuario_registro_id']);

          for (final registro in cadeia) {
            final registroId = _inteiro(registro['id']);
            if (registroId != null) idsVinculados.add(registroId);
          }
        }

        final espontaneos = _registros
            .where(
              (item) =>
                  _inteiro(item['acompanhamento_id']) == id &&
                  item['tipo_atendimento'] == 'pos_tratamento' &&
                  !idsVinculados.contains(_inteiro(item['id'])) &&
                  !_corrigido(item),
            )
            .toList();

        final itens = <MapEntry<DateTime, Widget>>[
          for (final retorno in historico)
            MapEntry(
              _momentoRetorno(retorno),
              _cardRetorno(retorno, false, id),
            ),
          for (final registro in espontaneos)
            MapEntry(
              DateTime.tryParse('${registro['data_atendimento']}') ??
                  DateTime(1900),
              _cardEspontaneo(registro),
            ),
        ]..sort((a, b) => b.key.compareTo(a.key));

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!ativo) ...[
                Text(
                  'Acompanhamento anterior · ${_data(vinculo['data_inicio_pos_tratamento'])}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _secundario,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (vinculo['status'] == 'interrompido') ...[
                _cardInterrupcao(
                  data: _data(vinculo['data_encerramento']),
                  motivo:
                      '${vinculo['motivo_encerramento'] ?? 'Não registrado'}',
                  profissional:
                      '${vinculo['enfermeiro_encerramento_nome'] ?? 'Não informado'}',
                  origem: vinculo['origem_interrupcao']?.toString(),
                  motivoPaciente: vinculo['motivo_paciente']?.toString(),
                ),
                const SizedBox(height: 12),
              ],
              for (final i in (vinculo['interrupcoes'] as List? ?? [])) ...[
                _cardInterrupcao(
                  data: _data(i['data_encerramento']),
                  motivo: '${i['motivo'] ?? 'Não registrado'}',
                  profissional: '${i['profissional'] ?? 'Não informado'}',
                  origem: i['origem_interrupcao']?.toString(),
                  motivoPaciente: i['motivo_paciente']?.toString(),
                  anterior: true,
                ),
                const SizedBox(height: 12),
              ],
              if (ativo || pendentes.isNotEmpty) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _tituloAtendimentos('Agendamentos', pendentes.length),
                    if (ativo)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _gerenciarRetorno(id),
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              size: 18,
                            ),
                            label: const Text('Agendar retorno'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _verde,
                              side: const BorderSide(color: _borda),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            style: _botao(_verde),
                            onPressed: () => _abrirFormulario(),
                            icon: const Icon(Icons.assignment_add, size: 18),
                            label: const Text('Registrar atendimento'),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (pendentes.isEmpty)
                  _vazioAtendimentos('Nenhum atendimento agendado.'),
                for (final retorno in pendentes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _cardRetorno(retorno, ativo, id),
                  ),
                const SizedBox(height: 20),
              ],
              _tituloAtendimentos(
                'Histórico de atendimentos',
                historico
                        .where((item) => item['status'] != 'cancelado')
                        .length +
                    espontaneos.length,
              ),
              const SizedBox(height: 12),
              if (itens.isEmpty)
                _vazioAtendimentos('Nenhum atendimento no histórico.'),
              for (final item in itens)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: item.value,
                ),
            ],
          ),
        );
      },
    );
  }

  bool _corrigido(Map<String, dynamic> registro) {
    return registro['possui_correcao'] == true ||
        '${registro['possui_correcao']}' == '1' ||
        _registros.any(
          (item) =>
              _inteiro(item['registro_anterior_id']) ==
              _inteiro(registro['id']),
        );
  }

  Future<void> _abrirFormulario({
    Map<String, dynamic>? registro,
    Map<String, dynamic>? agendamento,
  }) async {
    if (registro == null && !_podeRegistrar) return;

    List<Map<String, dynamic>> agendamentos = [];

    if (registro == null &&
        _vinculosAtivos.single['status'] == 'pos_tratamento') {
      try {
        final resposta = await _retornosService.listarEnfermeira(
          _inteiro(_vinculosAtivos.single['id'])!,
        );

        if (resposta['success'] != true) {
          throw Exception('Agendamentos indisponíveis.');
        }

        agendamentos =
            List<Map<String, dynamic>>.from(
              resposta['agendamentos'] ?? [],
            ).where((item) {
              final momento = DateTime.tryParse(
                '${item['data_agendamento']}T${item['horario']}:00',
              );

              return item['status'] == 'agendado' &&
                  momento != null &&
                  !momento.isAfter(DateTime.now());
            }).toList();
      } catch (_) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível consultar os agendamentos.'),
          ),
        );
        return;
      }
    }

    if (!mounted) return;

    final resultado = await AppModal.show<bool>(
      context,
      barrierDismissible: true,
      builder: (_) => _RegistroModal(
        usuarioId: widget.usuarioId,
        acompanhamento: registro == null ? _vinculosAtivos.single : null,
        registro: registro,
        agendamento: agendamento,
        agendamentos: agendamentos,
      ),
    );

    if (!mounted || resultado != true) return;

    await _carregar();
  }

  Future<void> _abrirDetalhes(Map<String, dynamic> registro) async {
    final corrigir = await showBlurDialog<bool>(
      context: context,
      builder: (_) =>
          _DetalhesModal(registro: registro, corrigido: _corrigido(registro)),
    );

    if (!mounted || corrigir != true) return;

    await _abrirFormulario(registro: registro);
  }

  Widget _icone(IconData icone, Color cor) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icone, color: cor, size: 22),
    );
  }

  Widget _indicador(String titulo, String valor, IconData icone, Color cor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color.alphaBlend(cor.withValues(alpha: 0.08), Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(icone, cor),
          const SizedBox(height: 16),
          Text(
            valor,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              color: cor,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: _secundario,
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadoVazio({
    required IconData icone,
    required String titulo,
    required String descricao,
    required String acao,
    required VoidCallback? onPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      decoration: BoxDecoration(
        color: _azul.withValues(alpha: 0.025),
        border: Border.all(color: _azul.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _azul.withValues(alpha: 0.07),
            ),
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _azul.withValues(alpha: 0.12),
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _azul.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: _azul, size: 26),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _texto,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Text(
              descricao,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                height: 1.6,
                color: _secundario,
              ),
            ),
          ),
          if (onPressed != null) ...[
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(_erro == null ? Icons.add : Icons.refresh, size: 19),
              label: Text(acao),
              style: _botao(_erro == null ? _verde : _azul),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cardRegistro(Map<String, dynamic> registro) {
    final cor = _corSituacao(registro['situacao_tabagismo']);
    final corrigido = _corrigido(registro);
    final correcao = registro['registro_anterior_id'] != null;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirDetalhes(registro),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _icone(Icons.assignment_outlined, _azul),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tipos[registro['tipo_atendimento']] ?? 'Atendimento',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _texto,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_data(registro['data_atendimento'])} · '
                          '${_valor(registro['enfermeiro_nome'])}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: _secundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _azul),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _selo(
                    _situacoes[registro['situacao_tabagismo']] ??
                        'Não informado',
                    cor,
                  ),
                  if (registro['tipo_atendimento'] == 'pos_tratamento')
                    _selo('Pós-tratamento', const Color(0xFF8564A7)),
                  if (corrigido) _selo('Versão anterior', _secundario),
                  if (correcao) _selo('Correção', _azul),
                  if (registro['cigarros_por_dia'] != null)
                    _selo(
                      '${registro['cigarros_por_dia']} cigarros/dia',
                      _azul,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _valor(registro['observacoes']),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.6,
                  color: _secundario,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _abrirDetalhes(registro),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Ver detalhes'),
                  style: TextButton.styleFrom(foregroundColor: _azul),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumoVinculo() {
    final vinculo = _podeRegistrar ? _vinculosAtivos.single : null;
    final posTratamento = vinculo?['status'] == 'pos_tratamento';

    final cor = vinculo == null
        ? _secundario
        : posTratamento
        ? const Color(0xFF8564A7)
        : _verde;

    final titulo = vinculo == null
        ? 'Prontuário sem vínculo ativo válido'
        : posTratamento
        ? 'Pós-tratamento'
        : 'Em tratamento';

    final descricao = vinculo == null
        ? _mensagemBloqueio
        : posTratamento
        ? 'Novos atendimentos serão vinculados ao pós-tratamento, independentemente da conclusão da turma.'
        : 'Novos atendimentos serão vinculados ao tratamento atual.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.06),
        border: Border.all(color: cor.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(
            vinculo == null
                ? Icons.lock_outline_rounded
                : Icons.medical_services_outlined,
            cor,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  descricao,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.6,
                    color: _secundario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: cor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator(color: _azul)),
      );
    }

    if (_erro != null) {
      return _estadoVazio(
        icone: Icons.error_outline_rounded,
        titulo: 'Não foi possível carregar o prontuário',
        descricao: _erro!,
        acao: 'Tentar novamente',
        onPressed: _carregar,
      );
    }

    final emPosTratamento =
        _podeRegistrar && _vinculosAtivos.single['status'] == 'pos_tratamento';

    final idsPosTratamento = _acompanhamentos
        .where(
          (item) =>
              item['status'] == 'pos_tratamento' ||
              item['data_inicio_pos_tratamento'] != null,
        )
        .map((item) => _inteiro(item['id']))
        .toSet();

    final registrosGerais = _registros
        .where(
          (item) =>
              item['tipo_atendimento'] != 'pos_tratamento' ||
              !idsPosTratamento.contains(_inteiro(item['acompanhamento_id'])),
        )
        .toList();

    final atuais = _registros
        .where((registro) => !_corrigido(registro))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final primeiro = _indicador(
              'Atendimentos registrados',
              '${atuais.length}',
              Icons.assignment_turned_in_outlined,
              _azul,
            );

            final segundo = _indicador(
              'Último atendimento',
              atuais.isEmpty
                  ? 'Nenhum'
                  : _data(atuais.first['data_atendimento']),
              Icons.calendar_today_outlined,
              _verde,
            );

            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [primeiro, const SizedBox(height: 14), segundo],
              );
            }

            return Row(
              children: [
                Expanded(child: primeiro),
                const SizedBox(width: 14),
                Expanded(child: segundo),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        _resumoVinculo(),
        const SizedBox(height: 24),
        _painelRetornos(),
        if (registrosGerais.isEmpty &&
            !emPosTratamento &&
            (idsPosTratamento.isEmpty || _podeRegistrar))
          _estadoVazio(
            icone: Icons.assignment_outlined,
            titulo: 'Nenhum atendimento registrado',
            descricao:
                'Os registros de acompanhamento deste paciente '
                'serão apresentados aqui.',
            acao: 'Registrar atendimento',
            onPressed: _podeRegistrar ? () => _abrirFormulario() : null,
          )
        else if (registrosGerais.isNotEmpty) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              const Text(
                'Histórico do tratamento',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _texto,
                ),
              ),
              if (_podeRegistrar && !emPosTratamento)
                FilledButton.icon(
                  onPressed: () => _abrirFormulario(),
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Registrar atendimento'),
                  style: _botao(_verde),
                ),
            ],
          ),
          const SizedBox(height: 18),
          for (final registro in registrosGerais)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _cardRegistro(registro),
            ),
        ],
      ],
    );
  }
}

class _RegistroModal extends StatefulWidget {
  final Map<String, dynamic>? agendamento;
  final List<Map<String, dynamic>> agendamentos;
  final int usuarioId;
  final Map<String, dynamic>? acompanhamento;
  final Map<String, dynamic>? registro;

  const _RegistroModal({
    required this.usuarioId,
    required this.acompanhamento,
    this.agendamento,
    this.agendamentos = const [],
    this.registro,
  });

  @override
  State<_RegistroModal> createState() => _RegistroModalState();
}

class _RegistroModalState extends State<_RegistroModal> {
  final _form = GlobalKey<FormState>();
  final _service = ProntuarioService();

  final _dataController = TextEditingController();
  final _cigarros = TextEditingController();
  final _sintomas = TextEditingController();
  final _observacoes = TextEditingController();
  final _orientacoes = TextEditingController();
  final _encaminhamentos = TextEditingController();
  final _motivo = TextEditingController();

  DateTime _dia = DateTime.now();
  String _tipo = 'acompanhamento';
  String _situacao = 'nao_informado';
  int? _matriculaId;
  int? _acompanhamentoId;
  Map<String, dynamic>? _agendamentoSelecionado;
  String _origemAtendimento = 'espontaneo';

  bool get _posTratamento =>
      widget.acompanhamento?['status'] == 'pos_tratamento';

  Map<String, String> get _tiposPermitidos {
    if (_corrigindo) return _tipos;

    if (_posTratamento) {
      return const {'pos_tratamento': 'Pós-tratamento'};
    }

    return Map<String, String>.from(_tipos)..remove('pos_tratamento');
  }

  bool _salvando = false;
  String? _erro;

  bool get _corrigindo => widget.registro != null;

  @override
  void initState() {
    super.initState();

    _acompanhamentoId = _inteiro(widget.acompanhamento?['id']);
    _matriculaId = _inteiro(widget.acompanhamento?['matricula_id']);

    if (_posTratamento) {
      _tipo = 'pos_tratamento';
    }

    if (widget.agendamentos.isNotEmpty) {
      _origemAtendimento = 'agendado';
    }

    if (widget.agendamento != null) {
      for (final item in widget.agendamentos) {
        if (_inteiro(item['id']) == _inteiro(widget.agendamento?['id'])) {
          _agendamentoSelecionado = item;
          _dia = DateTime.parse('${item['data_agendamento']}');
          break;
        }
      }
    }

    _dataController.text = _data(_iso(_dia));

    final registro = widget.registro;
    if (registro == null) return;

    _dia =
        DateTime.tryParse('${registro['data_atendimento']}') ?? DateTime.now();

    _dataController.text = _data(_iso(_dia));

    _tipo = registro['tipo_atendimento'] ?? 'acompanhamento';
    _situacao = registro['situacao_tabagismo'] ?? 'nao_informado';

    _cigarros.text = registro['cigarros_por_dia']?.toString() ?? '';
    _sintomas.text = registro['sintomas']?.toString() ?? '';
    _observacoes.text = registro['observacoes']?.toString() ?? '';
    _orientacoes.text = registro['orientacoes']?.toString() ?? '';
    _encaminhamentos.text = registro['encaminhamentos']?.toString() ?? '';
  }

  @override
  void dispose() {
    _dataController.dispose();
    _cigarros.dispose();
    _sintomas.dispose();
    _observacoes.dispose();
    _orientacoes.dispose();
    _encaminhamentos.dispose();
    _motivo.dispose();
    super.dispose();
  }

  DateTime? _interpretarData(String valor) {
    final partes = valor.split('/');

    if (partes.length != 3 ||
        partes[0].length != 2 ||
        partes[1].length != 2 ||
        partes[2].length != 4) {
      return null;
    }

    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final ano = int.tryParse(partes[2]);

    if (dia == null || mes == null || ano == null || ano < 1900) {
      return null;
    }

    final data = DateTime(ano, mes, dia);

    if (data.day != dia || data.month != mes || data.year != ano) {
      return null;
    }

    return data;
  }

  bool get _podeSalvar {
    if (_salvando || _observacoes.text.trim().isEmpty) return false;

    if (!_corrigindo &&
        _posTratamento &&
        _origemAtendimento == 'agendado' &&
        _agendamentoSelecionado == null) {
      return false;
    }

    if (_corrigindo && _motivo.text.trim().isEmpty) return false;

    if (!_corrigindo) {
      if (_interpretarData(_dataController.text) == null ||
          _acompanhamentoId == null ||
          !_tiposPermitidos.containsKey(_tipo) ||
          (!_posTratamento && _matriculaId == null)) {
        return false;
      }
    }

    if (_cigarros.text.isNotEmpty) {
      final numero = int.tryParse(_cigarros.text);

      if (numero == null ||
          numero < 0 ||
          numero > 2147483647 ||
          (_situacao == 'sem_fumar' && numero > 0)) {
        return false;
      }
    }

    return true;
  }

  Future<void> _salvar() async {
    if (!_podeSalvar || !_form.currentState!.validate()) return;

    if (!_corrigindo) {
      final data = _interpretarData(_dataController.text);

      if (data == null) return;

      _dia = data;
    }

    if (!_corrigindo &&
        (_acompanhamentoId == null ||
            !_tiposPermitidos.containsKey(_tipo) ||
            (!_posTratamento && _matriculaId == null))) {
      setState(() => _erro = 'Vínculo assistencial inválido.');
      return;
    }

    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      final consumo = int.tryParse(_cigarros.text);

      final Map<String, dynamic> resposta;

      if (_corrigindo) {
        resposta = await _service.corrigir(
          registroId: _inteiro(widget.registro!['id'])!,
          situacaoTabagismo: _situacao,
          observacoes: _observacoes.text,
          motivoCorrecao: _motivo.text,
          cigarrosPorDia: consumo,
          sintomas: _sintomas.text,
          orientacoes: _orientacoes.text,
          encaminhamentos: _encaminhamentos.text,
        );
      } else {
        resposta = await _service.criar(
          usuarioId: widget.usuarioId,
          dataAtendimento: _iso(_dia),
          tipoAtendimento: _tipo,
          situacaoTabagismo: _situacao,
          observacoes: _observacoes.text,
          acompanhamentoId: _acompanhamentoId,
          agendamentoId: _origemAtendimento == 'agendado'
              ? _inteiro(_agendamentoSelecionado?['id'])
              : null,
          matriculaId: _posTratamento ? null : _matriculaId,
          cigarrosPorDia: consumo,
          sintomas: _sintomas.text,
          orientacoes: _orientacoes.text,
          encaminhamentos: _encaminhamentos.text,
        );
      }

      if (resposta['success'] != true) {
        throw Exception(
          resposta['error'] ?? 'Não foi possível salvar o atendimento.',
        );
      }

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (erro) {
      if (!mounted) return;

      setState(() {
        _salvando = false;
        _erro = 'Não foi possível concluir a operação.';
      });
    }
  }

  InputDecoration _decoracao(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _borda),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _azul, width: 1.5),
      ),
    );
  }

  Widget _titulo(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Text(
        titulo,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: _texto,
        ),
      ),
    );
  }

  Widget _campo(
    String titulo,
    TextEditingController controller, {
    bool obrigatorio = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_salvando,
        minLines: 3,
        maxLines: 6,
        maxLength: 10000,
        decoration: _decoracao(
          obrigatorio ? '$titulo *' : titulo,
        ).copyWith(counterText: ''),
        validator: (valor) {
          if (obrigatorio && (valor ?? '').trim().isEmpty) {
            return 'Preenchimento obrigatório.';
          }
          return null;
        },
      ),
    );
  }

  Widget _selecao(
    String titulo,
    String valor,
    Map<String, String> opcoes,
    ValueChanged<String?>? onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        initialValue: valor,
        isExpanded: true,
        decoration: _decoracao(titulo),
        items: opcoes.entries.map((item) {
          return DropdownMenuItem(value: item.key, child: Text(item.value));
        }).toList(),
        onChanged: _salvando ? null : onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: AppModal(
        maxWidth: 720,
        maxHeightFactor: 0.9,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 720,
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Column(
            children: [
              _CabecalhoModal(
                titulo: _corrigindo
                    ? 'Corrigir atendimento'
                    : 'Registrar atendimento',
                icone: _corrigindo
                    ? Icons.edit_note_rounded
                    : Icons.assignment_outlined,
                onClose: _salvando
                    ? null
                    : () => Navigator.of(context, rootNavigator: true).pop(),
              ),
              const Divider(height: 1, color: _borda),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    onChanged: () => setState(() {}),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _titulo('Identificação do atendimento'),
                        if (!_corrigindo && _posTratamento) ...[
                          _selecao(
                            'Origem do atendimento',
                            _origemAtendimento,
                            {
                              if (widget.agendamentos.isNotEmpty)
                                'agendado': 'Atendimento agendado',
                              'espontaneo': 'Atendimento espontâneo',
                            },
                            (valor) {
                              if (valor == null) return;

                              setState(() {
                                _origemAtendimento = valor;
                                _agendamentoSelecionado = null;
                                _dia = DateTime.now();
                                _dataController.text = _data(_iso(_dia));
                              });
                            },
                          ),
                          if (_origemAtendimento == 'agendado') ...[
                            DropdownButtonFormField<int>(
                              key: ValueKey(_origemAtendimento),
                              initialValue: _inteiro(
                                _agendamentoSelecionado?['id'],
                              ),
                              isExpanded: true,
                              decoration: _decoracao('Agendamento *'),
                              items: widget.agendamentos.map((item) {
                                return DropdownMenuItem<int>(
                                  value: _inteiro(item['id']),
                                  child: Text(
                                    '${_data(item['data_agendamento'])} às ${item['horario']}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: _salvando
                                  ? null
                                  : (valor) {
                                      if (valor == null) return;

                                      setState(() {
                                        _agendamentoSelecionado = widget
                                            .agendamentos
                                            .firstWhere(
                                              (item) =>
                                                  _inteiro(item['id']) == valor,
                                            );

                                        _dia = DateTime.parse(
                                          '${_agendamentoSelecionado!['data_agendamento']}',
                                        );

                                        _dataController.text = _data(
                                          _iso(_dia),
                                        );
                                      });
                                    },
                              validator: (valor) => valor == null
                                  ? 'Selecione um agendamento.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (widget.agendamentos.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Text(
                                'Nenhum agendamento disponível para registro neste momento.',
                                style: TextStyle(
                                  color: _secundario,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                        TextFormField(
                          controller: _dataController,
                          enabled:
                              !_corrigindo &&
                              !_salvando &&
                              _origemAtendimento != 'agendado',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(8),
                            _DataAtendimentoFormatter(),
                          ],
                          decoration: _decoracao('Data do atendimento *')
                              .copyWith(
                                hintText: 'DD/MM/AAAA',
                                suffixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                  color: _azul,
                                  size: 19,
                                ),
                              ),
                          validator: (valor) {
                            if ((valor ?? '').trim().isEmpty) {
                              return 'Informe a data do atendimento.';
                            }

                            final data = _interpretarData(valor!);

                            if (data == null) {
                              return 'Informe uma data válida.';
                            }

                            final agora = DateTime.now();
                            final hoje = DateTime(
                              agora.year,
                              agora.month,
                              agora.day,
                            );

                            if (data.isAfter(hoje)) {
                              return 'A data não pode ser futura.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _selecao(
                          'Tipo de atendimento',
                          _tipo,
                          _tiposPermitidos,
                          _corrigindo || _posTratamento
                              ? null
                              : (valor) {
                                  if (valor != null) {
                                    setState(() => _tipo = valor);
                                  }
                                },
                        ),
                        if (!_corrigindo)
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _suave,
                              border: Border.all(color: _borda),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _posTratamento
                                      ? 'Vínculo de pós-tratamento'
                                      : 'Vínculo de tratamento',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _texto,
                                  ),
                                ),
                                if (!_posTratamento &&
                                    _matriculaId != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Matrícula nº $_matriculaId',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: _secundario,
                                    ),
                                  ),
                                ],
                                if (_posTratamento) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Início do pós-tratamento: ${_data(widget.acompanhamento?['data_inicio_pos_tratamento'])}',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: _secundario,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        const Divider(color: _borda),
                        _titulo('Situação do paciente'),
                        _selecao(
                          'Situação do tabagismo',
                          _situacao,
                          _situacoes,
                          (valor) {
                            if (valor == null) return;
                            setState(() {
                              _situacao = valor;
                              if (valor == 'sem_fumar') {
                                _cigarros.text = '0';
                              }
                            });
                          },
                        ),
                        TextFormField(
                          controller: _cigarros,
                          enabled: !_salvando && _situacao != 'sem_fumar',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _decoracao('Cigarros por dia'),
                          validator: (valor) {
                            if ((valor ?? '').isEmpty) return null;
                            final numero = int.tryParse(valor!);
                            if (numero == null ||
                                numero < 0 ||
                                numero > 2147483647) {
                              return 'Informe um consumo válido.';
                            }
                            if (_situacao == 'sem_fumar' && numero > 0) {
                              return 'O consumo deve ser zero.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        const Divider(color: _borda),
                        _titulo('Registro do acompanhamento'),
                        _campo('Sintomas', _sintomas),
                        _campo('Observações', _observacoes, obrigatorio: true),
                        _campo('Orientações', _orientacoes),
                        _campo('Encaminhamentos', _encaminhamentos),
                        if (_corrigindo)
                          _campo(
                            'Motivo da correção',
                            _motivo,
                            obrigatorio: true,
                          ),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: _azul,
                                size: 21,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'A autoria será registrada automaticamente. '
                                  'Eventuais correções preservarão o registro original.',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    height: 1.5,
                                    color: _azul,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_erro != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            _erro!,
                            style: const TextStyle(
                              color: Color(0xFFB85D53),
                              fontFamily: 'Inter',
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: _borda),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _salvando
                            ? null
                            : () => Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _secundario,
                          padding: const EdgeInsets.all(15),
                          side: const BorderSide(color: _borda),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _podeSalvar ? _salvar : null,
                        style: _botao(_verde).copyWith(
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.disabled)
                                ? const Color(0xFFE0E0E0)
                                : _verde,
                          ),
                          foregroundColor: const WidgetStatePropertyAll(
                            Colors.white,
                          ),
                          iconColor: const WidgetStatePropertyAll(Colors.white),
                        ),
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _corrigindo
                                    ? Icons.save_outlined
                                    : Icons.add_rounded,
                                size: 20,
                              ),
                        label: Text(
                          _salvando
                              ? 'Salvando...'
                              : _corrigindo
                              ? 'Salvar correção'
                              : 'Registrar',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CabecalhoModal extends StatelessWidget {
  final String titulo;
  final IconData icone;
  final VoidCallback? onClose;

  const _CabecalhoModal({
    required this.titulo,
    required this.icone,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return ModalHeader(
      icon: icone,
      title: titulo,
      closeEnabled: onClose != null,
      onClose: onClose,
    );
  }
}

class _DetalhesModal extends StatelessWidget {
  final Map<String, dynamic> registro;
  final bool corrigido;

  const _DetalhesModal({required this.registro, required this.corrigido});

  Widget _campo(String titulo, dynamic valor) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _suave,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _secundario,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            _valor(valor),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.6,
              color: _texto,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppModal(
      maxWidth: 720,
      maxHeightFactor: 1.0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          children: [
            _CabecalhoModal(
              titulo: 'Detalhes do atendimento',
              icone: Icons.assignment_outlined,
              onClose: () => Navigator.of(context, rootNavigator: true).pop(),
            ),
            const Divider(height: 1, color: _borda),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (corrigido)
                      _campo(
                        'Histórico de correções',
                        'Este registro possui uma versão posterior.',
                      ),
                    _campo('Registro', '#${registro['id']}'),
                    _campo(
                      'Data do atendimento',
                      _data(registro['data_atendimento']),
                    ),
                    _campo(
                      'Tipo de atendimento',
                      _tipos[registro['tipo_atendimento']],
                    ),
                    _campo(
                      'Profissional responsável',
                      registro['enfermeiro_nome'],
                    ),
                    _campo('Unidade', registro['upa_nome']),
                    if (registro['tipo_atendimento'] != 'pos_tratamento')
                      _campo('Turma', registro['turma_horario']),
                    if (registro['numero_aula'] != null)
                      _campo('Aula', registro['numero_aula']),
                    _campo(
                      'Situação do tabagismo',
                      _situacoes[registro['situacao_tabagismo']],
                    ),
                    _campo('Cigarros por dia', registro['cigarros_por_dia']),
                    _campo('Sintomas', registro['sintomas']),
                    _campo('Observações', registro['observacoes']),
                    _campo('Orientações', registro['orientacoes']),
                    _campo('Encaminhamentos', registro['encaminhamentos']),
                    if (registro['registro_anterior_id'] != null) ...[
                      _campo(
                        'Registro anterior',
                        '#${registro['registro_anterior_id']}',
                      ),
                      _campo('Motivo da correção', registro['motivo_correcao']),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: _borda),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _secundario,
                        padding: const EdgeInsets.all(15),
                      ),
                      child: const Text('Fechar'),
                    ),
                  ),
                  if (!corrigido) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(
                          context,
                          rootNavigator: true,
                        ).pop(true),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Corrigir registro'),
                        style: _botao(_azul),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DataAtendimentoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();

    for (var i = 0; i < digitos.length && i < 8; i++) {
      if (i == 2 || i == 4) {
        buffer.write('/');
      }

      buffer.write(digitos[i]);
    }

    final texto = buffer.toString();

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

Widget _cardInterrupcao({
  required String data,
  required String motivo,
  required String profissional,
  String? origem,
  String? motivoPaciente,
  bool anterior = false,
}) {
  const cor = Color(0xFF985B3D);
  Widget detalhe(IconData icone, String titulo, String valor) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icone, color: cor, size: 18),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 12, color: Color(0xFF667078)),
            ),
            const SizedBox(height: 4),
            Text(
              valor,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    ],
  );
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F0EB),
      border: Border.all(color: const Color(0xFFE4CFC1)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, color: cor, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                anterior
                    ? 'Interrupção anterior'
                    : 'Acompanhamento interrompido',
                style: const TextStyle(
                  color: cor,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        detalhe(Icons.calendar_today_outlined, 'Data da interrupção', data),
        const SizedBox(height: 12),
        detalhe(Icons.person_outline, 'Profissional responsável', profissional),
        const SizedBox(height: 12),
        detalhe(
          Icons.assignment_ind_outlined,
          'Solicitado pelo paciente',
          origem == 'paciente'
              ? 'Sim'
              : origem == 'enfermeira'
              ? 'Não — decisão da equipe'
              : 'Origem não registrada',
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFE4CFC1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (origem == 'paciente') ...[
                detalhe(
                  Icons.person_outline_rounded,
                  'Justificativa do paciente',
                  motivoPaciente?.trim().isNotEmpty == true
                      ? motivoPaciente!
                      : 'Justificativa não vinculada ao registro.',
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: Color(0xFFE4CFC1)),
                const SizedBox(height: 14),
              ],
              detalhe(
                Icons.medical_services_outlined,
                'Justificativa da enfermeira',
                motivo,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

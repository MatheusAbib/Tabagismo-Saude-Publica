import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'package:tabagismo_app/widgets/shared/modals/modals.dart';

Future<void> abrirCronogramaTurma(
  BuildContext context, {
  required int turmaId,
  required String nome,
  required VoidCallback onAlterado,
}) {
  return showBlurGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar cronograma',
    barrierColor: ModalBlur.barrierColor,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) {
      final size = MediaQuery.sizeOf(context);
      final largura = size.width < 760
          ? size.width
          : (size.width * .85).clamp(0.0, 1100.0).toDouble();
      return Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: largura,
          height: size.height,
          child: ClipRect(
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: Size(largura, size.height)),
              child: _CronogramaTurmaSidebar(
                turmaId: turmaId,
                nome: nome,
                onAlterado: onAlterado,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        SlideTransition(
          position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
              .animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                ),
              ),
          child: child,
        ),
  );
}

class _CronogramaTurmaSidebar extends StatefulWidget {
  final int turmaId;
  final String nome;
  final VoidCallback onAlterado;
  const _CronogramaTurmaSidebar({
    required this.turmaId,
    required this.nome,
    required this.onAlterado,
  });
  @override
  State<_CronogramaTurmaSidebar> createState() =>
      _CronogramaTurmaSidebarState();
}

class _CronogramaTurmaSidebarState extends State<_CronogramaTurmaSidebar> {
  final _numero = TextEditingController();
  final _service = AuthService();
  Map<String, dynamic>? _turma;
  DateTime? _data;
  bool _ocupado = true;
  String? _erro;
  static const _azul = Color(0xFF426E8C);
  static const _borda = Color(0xFFE4E0D6);
  static const _vermelho = Color(0xFFC65D47);
  int _int(dynamic v) => int.tryParse('$v') ?? 0;
  String _str(dynamic v) => v?.toString() ?? '';
  List<Map<String, dynamic>> get _aulas =>
      ((_turma?['aulas'] as List?) ?? [])
          .whereType<Map>()
          .map((a) => Map<String, dynamic>.from(a))
          .toList()
        ..sort(
          (a, b) => _int(a['numero_aula']).compareTo(_int(b['numero_aula'])),
        );
  String get _horario => _str(_turma?['horario']);
  DateTime? _dataAula(Map<String, dynamic> aula) {
    final partes = _str(aula['data_formatada']).split('/');
    if (partes.length == 3) {
      final d = int.tryParse(partes[0]);
      final m = int.tryParse(partes[1]);
      final y = int.tryParse(partes[2]);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    final data = DateTime.tryParse(_str(aula['data']));
    return data == null ? null : DateTime(data.year, data.month, data.day);
  }

  int? get _mes {
    final data = _data;
    if (data == null) return null;
    final datas = _aulas.map(_dataAula).whereType<DateTime>().toList()..sort();
    final inicio = datas.isEmpty ? data : datas.first;
    if (data.isBefore(inicio)) return null;
    final mes = (data.year - inicio.year) * 12 + data.month - inicio.month + 1;
    return mes >= 1 && mes <= 6 ? mes : null;
  }

  int? get _diaSemanaTurma {
    final dia = _str(_turma?['dia_semana'])
        .trim()
        .toLowerCase()
        .replaceAll('\u00e7', 'c')
        .replaceAll('\u00e1', 'a')
        .split(RegExp(r'[\s-]+'))
        .first;

    const dias = {
      'segunda': DateTime.monday,
      'terca': DateTime.tuesday,
      'quarta': DateTime.wednesday,
      'quinta': DateTime.thursday,
      'sexta': DateTime.friday,
      'sabado': DateTime.saturday,
      'domingo': DateTime.sunday,
    };

    return dias[dia];
  }

  bool _dataPermitida(DateTime data) =>
      _diaSemanaTurma != null && data.weekday == _diaSemanaTurma;

  bool get _numeroValido =>
      _int(_numero.text) > 0 &&
      !_aulas.any((a) => _int(a['numero_aula']) == _int(_numero.text));
  bool get _valido =>
      !_ocupado &&
      _erro == null &&
      _turma != null &&
      _horario.isNotEmpty &&
      _numeroValido &&
      _data != null &&
      _dataPermitida(_data!) &&
      _mes != null;
  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final resposta = await _service.getTurmasComCronograma();
      final turmas = (resposta['turmas'] as List? ?? []).whereType<Map>().where(
        (t) => _int(t['id']) == widget.turmaId,
      );
      if (!mounted) return;
      if (turmas.isEmpty) throw StateError('Turma não encontrada na unidade.');
      setState(() {
        _turma = Map<String, dynamic>.from(turmas.first);
        _erro = null;
        _data = null;
        _numero.text =
            (_aulas.fold<int>(
                      0,
                      (m, a) => _int(a['numero_aula']) > m
                          ? _int(a['numero_aula'])
                          : m,
                    ) +
                    1)
                .toString();
      });
    } catch (e) {
      if (mounted) setState(() => _erro = '$e');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _alterar(
    Future<void> Function() operacao,
    String mensagem,
  ) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await operacao();
      widget.onAlterado();
      if (!mounted) return;
      ToastService.showSuccess(context, mensagem);
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      ToastService.showError(
        context,
        'Não foi possível concluir a operação: $e',
      );
      setState(() => _ocupado = false);
    }
  }

  Future<void> _excluir([int? id]) async {
    if (_ocupado || _erro != null) return;
    final todas = id == null;
    final confirmar = await AppModal.show<bool>(
      context,
      builder: (ctx) => AppModal(
        maxWidth: 470,
        header: ModalHeader(
          icon: Icons.delete_outline,
          title: todas ? 'Excluir todas as aulas' : 'Excluir aula',
          subtitle: widget.nome,
          iconColor: _vermelho,
          iconBackground: const Color(0xFFF8ECEA),
        ),
        body: Text(
          todas
              ? 'Excluir todas as ${_aulas.length} aulas desta turma? Aulas com registros vinculados impedem a operação.'
              : 'Excluir esta aula? A ação não pode ser desfeita.',
        ),
        footer: ModalFooter(
          actions: [
            ModalActionButton(
              label: 'Cancelar',
              icon: Icons.close,
              variant: ModalButtonVariant.secondary,
              onPressed: () => Navigator.pop(ctx, false),
            ),
            ModalActionButton(
              label: 'Excluir',
              icon: Icons.delete_outline,
              variant: ModalButtonVariant.danger,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted || confirmar != true) return;
    await _alterar(
      () => id == null
          ? _service.deletarTodasAulasCronograma(widget.turmaId)
          : _service.deletarAulaCronograma(id),
      todas ? 'Todas as aulas foram excluídas.' : 'Aula excluída com sucesso!',
    );
  }

  String _formatar(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  InputDecoration _campo(String titulo, IconData icone, {String? erro}) =>
      InputDecoration(
        labelText: titulo,
        prefixIcon: Icon(icone, color: _azul, size: 19),
        errorText: erro,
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
      );
  Widget _painel(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _borda),
    ),
    child: child,
  );
  Future<void> _selecionarData() async {
    final diaSemana = _diaSemanaTurma;

    if (diaSemana == null) {
      ToastService.showError(
        context,
        'O dia da semana desta turma n\u00e3o foi identificado.',
      );
      return;
    }

    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final limite = hoje.add(const Duration(days: 365));

    var primeiraData = hoje;

    while (!_dataPermitida(primeiraData)) {
      primeiraData = DateTime(
        primeiraData.year,
        primeiraData.month,
        primeiraData.day + 1,
      );
    }

    final largura = MediaQuery.sizeOf(context).width;

    final resultado = await showCalendarDatePicker2Dialog(
      context: context,
      config: CalendarDatePicker2WithActionButtonsConfig(
        calendarType: CalendarDatePicker2Type.single,
        firstDate: hoje,
        lastDate: limite,
        currentDate: hoje,
        selectableDayPredicate: _dataPermitida,
        selectedDayHighlightColor: _azul,
        selectedDayTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        cancelButton: const Text('Cancelar'),
        okButton: const Text('Confirmar'),
      ),
      dialogSize: Size(largura < 400 ? largura - 32 : 350, 450),
      value: [_data ?? primeiraData],
    );

    if (!mounted ||
        resultado == null ||
        resultado.isEmpty ||
        resultado.first == null) {
      return;
    }

    final data = resultado.first!;

    if (!_dataPermitida(data)) return;

    setState(() => _data = data);
  }

  @override
  Widget build(BuildContext context) {
    final aulas = _aulas;
    return PopScope(
      canPop: !_ocupado,
      child: Material(
        color: const Color(0xFFFEFDFC),
        child: SafeArea(
          child: Column(
            children: [
              ModalHeader(
                icon: Icons.calendar_month_outlined,
                title: 'Cronograma da turma',
                subtitle: widget.nome,
                closeEnabled: !_ocupado,
              ),
              if (_ocupado)
                const LinearProgressIndicator(color: _azul, minHeight: 2),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_erro != null)
                        _painel(
                          Column(
                            children: [
                              Text(_erro!),
                              const SizedBox(height: 12),
                              ModalActionButton(
                                label: 'Tentar novamente',
                                icon: Icons.refresh,
                                onPressed: _ocupado
                                    ? null
                                    : () {
                                        setState(() => _ocupado = true);
                                        _carregar();
                                      },
                              ),
                            ],
                          ),
                        )
                      else if (_turma != null) ...[
                        _painel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${aulas.length} aulas cadastradas',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text('Horário fixo: $_horario'),
                              if (aulas.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                ModalActionButton(
                                  label: 'Excluir todas',
                                  icon: Icons.delete_sweep_outlined,
                                  variant: ModalButtonVariant.danger,
                                  onPressed: _ocupado ? null : () => _excluir(),
                                ),
                              ],
                              const SizedBox(height: 16),
                              if (aulas.isEmpty)
                                const Text(
                                  'Nenhuma aula cadastrada para esta turma.',
                                ),
                              for (final aula in aulas)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F8FA),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: _borda),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: const Color(
                                          0xFFE1EDF6,
                                        ),
                                        foregroundColor: _azul,
                                        child: Text(_str(aula['numero_aula'])),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Aula ${aula['numero_aula']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              '${_str(aula['data_formatada'])} · ${_str(aula['horario'])}',
                                            ),
                                          ],
                                        ),
                                      ),
                                      ModalIconButton(
                                        icon: Icons.delete_outline,
                                        tooltip: 'Excluir aula',
                                        color: _vermelho,
                                        background: const Color(0xFFF8ECEA),
                                        onPressed: _ocupado
                                            ? null
                                            : () => _excluir(_int(aula['id'])),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        _painel(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Adicionar nova aula',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _numero,
                                enabled: !_ocupado,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                onChanged: (_) => setState(() {}),
                                decoration: _campo(
                                  'Número da aula',
                                  Icons.format_list_numbered,
                                  erro: _numeroValido
                                      ? null
                                      : 'Informe um número válido e ainda não utilizado.',
                                ),
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _ocupado ? null : _selecionarData,
                                icon: const Icon(Icons.calendar_today_outlined),
                                label: Text(
                                  _data == null
                                      ? 'Selecionar data da aula'
                                      : _formatar(_data!),
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 52),
                                  foregroundColor: _azul,
                                ),
                              ),
                              if (_data != null && _mes == null)
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                    'A data deve estar entre o início e o sexto mês do programa.',
                                    style: TextStyle(color: _vermelho),
                                  ),
                                ),
                              const SizedBox(height: 14),
                              InputDecorator(
                                decoration: _campo(
                                  'Horário fixo',
                                  Icons.schedule_outlined,
                                ),
                                child: Text(_horario),
                              ),
                              const SizedBox(height: 14),
                              InputDecorator(
                                decoration: _campo(
                                  'Mês do programa',
                                  Icons.calendar_month_outlined,
                                ),
                                child: Text(
                                  _mes?.toString() ??
                                      'Calculado automaticamente',
                                ),
                              ),
                              const SizedBox(height: 18),
                              ModalActionButton(
                                label: 'Adicionar aula',
                                icon: Icons.add,
                                variant: ModalButtonVariant.success,
                                onPressed: _valido
                                    ? () {
                                        final numero = _int(_numero.text);
                                        final data = _data!
                                            .toIso8601String()
                                            .split('T')
                                            .first;
                                        final mes = _mes!;
                                        final horario = _horario;
                                        _alterar(
                                          () =>
                                              _service.adicionarAulaCronograma(
                                                widget.turmaId,
                                                numero,
                                                data,
                                                horario,
                                                mes,
                                              ),
                                          'Aula adicionada com sucesso!',
                                        );
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

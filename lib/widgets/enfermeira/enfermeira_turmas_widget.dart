import 'package:tabagismo_app/widgets/shared/modals/modals.dart';
import 'package:tabagismo_app/widgets/shared/button_states.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';
import 'package:tabagismo_app/widgets/enfermeira/enfermeira_cronograma_sidebar.dart';
import 'package:tabagismo_app/widgets/enfermeira/modals/presenca_historico_modal_widget.dart';

class ListaPresencaWidget extends StatefulWidget {
  final int upaId;
  final bool ativo;
  final int versao;

  final bool integrado;

  const ListaPresencaWidget({
    super.key,
    required this.upaId,
    this.ativo = true,
    this.versao = 0,
    this.integrado = false,
  });

  @override
  State<ListaPresencaWidget> createState() => _ListaPresencaWidgetState();
}

class _ListaPresencaWidgetState extends State<ListaPresencaWidget> {
  static const Color _background = Color(0xFFFEFDFC);
  static const Color _surface = Colors.white;
  static const Color _surfaceSoft = Color(0xFFF7F8FA);
  static const Color _border = Color(0xFFE4E0D6);
  static const Color _accentColor = Color(0xFF426E8C);
  static const Color _accentSoft = Color(0xFFE1EDF6);
  static const Color _textPrimary = Color(0xFF333333);
  static const Color _textSecondary = Color(0xFF667078);
  static const Color _successColor = Color(0xFF397C69);
  static const Color _successSoft = Color(0xFFE7F2EC);
  static const Color _warningColor = Color(0xFFD97706);
  static const Color _warningSoft = Color(0xFFFFF3E2);
  static const Color _dangerColor = Color(0xFFC65D47);
  static const Color _dangerSoft = Color(0xFFF8ECEA);

  late Future<Map<String, dynamic>> _presencasFuture;
  final Set<String> _turmasSalvando = {};
  bool _comParticipantes = true;
  String? _diaFiltro;
  String? _horarioFiltro;

  bool _possuiParticipantes(Map<String, dynamic> turma) {
    return _usuarios(
      turma,
    ).any((usuario) => usuario['status_matricula'] != 'cancelada');
  }

  String _diaTurma(Map<String, dynamic> turma) {
    return _texto(
      turma['dia_semana'],
      fallback: _texto(turma['nome']).split(' - ').first,
    );
  }

  String _horarioTurma(Map<String, dynamic> turma) {
    final nome = _texto(turma['nome']).split(' - ');
    final horario = _texto(
      turma['horario'],
      fallback: nome.length > 1 ? nome.last : '',
    );

    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(horario);

    if (match == null) return horario;

    return '${match.group(1)!.padLeft(2, '0')}:${match.group(2)}';
  }

  @override
  void initState() {
    super.initState();
    _presencasFuture = _buscarPresencas();
  }

  @override
  void didUpdateWidget(covariant ListaPresencaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.ativo &&
        (!oldWidget.ativo ||
            oldWidget.versao != widget.versao ||
            oldWidget.upaId != widget.upaId)) {
      _recarregar();
    }
  }

  Future<Map<String, dynamic>> _buscarPresencas() async {
    final service = AuthService();

    final respostas = await Future.wait([
      service.getUsuariosMatriculadosComPresencas(),
      service.getTurmasComCronograma(),
    ]);

    final presencas = respostas[0];
    final cronogramas = respostas[1];

    final turmasPresenca = (presencas['turmas'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final turmasCadastradas = (cronogramas['turmas'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    String normalizar(dynamic valor) {
      return (valor?.toString() ?? '').trim().toLowerCase().replaceAll(
        RegExp(r'\s+'),
        ' ',
      );
    }

    final turmas = <Map<String, dynamic>>[];

    for (final cadastrada in turmasCadastradas) {
      final nome = normalizar(cadastrada['nome']);

      final correspondentes = turmasPresenca.where(
        (turma) => normalizar(turma['nome']) == nome,
      );

      final encontrada = correspondentes.isEmpty
          ? <String, dynamic>{}
          : correspondentes.first;

      turmas.add({
        ...cadastrada,
        ...encontrada,
        'id': cadastrada['id'],
        'cronograma_editavel': true,
        'nome': cadastrada['nome'],
        'vagas_totais': cadastrada['vagas_totais'],
        'aulas': cadastrada['aulas'] ?? <dynamic>[],
        'usuarios': encontrada['usuarios'] ?? <dynamic>[],
      });
    }

    for (final turma in turmasPresenca) {
      final nome = normalizar(turma['nome']);

      if (!turmas.any((item) => normalizar(item['nome']) == nome)) {
        turmas.add(turma);
      }
    }

    return {...presencas, 'turmas': turmas};
  }

  Future<void> _recarregar() async {
    final future = _buscarPresencas();

    setState(() {
      _presencasFuture = future;
    });

    try {
      await future;
    } catch (_) {}
  }

  String _texto(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  int _inteiro(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  List<Map<String, dynamic>> _usuarios(Map<String, dynamic> turma) {
    final lista = turma['usuarios'];

    if (lista is! List) return [];

    return lista
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, List<Map<String, dynamic>>> _agruparTurmasPorDia(
    List<dynamic> turmas,
  ) {
    final grupos = <String, List<Map<String, dynamic>>>{};

    for (final item in turmas) {
      if (item is! Map) continue;

      final turma = Map<String, dynamic>.from(item);
      final nome = _texto(turma['nome']);
      final dia = nome.isEmpty ? 'Outros dias' : nome.split(' - ').first;

      grupos.putIfAbsent(dia, () => []);
      grupos[dia]!.add(turma);
    }

    const ordem = [
      'segunda',
      'terça',
      'terca',
      'quarta',
      'quinta',
      'sexta',
      'sábado',
      'sabado',
      'domingo',
    ];

    int indice(String dia) {
      final normalizado = dia.toLowerCase();

      for (var i = 0; i < ordem.length; i++) {
        if (normalizado.contains(ordem[i])) return i;
      }

      return 99;
    }

    final entries = grupos.entries.toList()
      ..sort((a, b) {
        final comparacao = indice(a.key).compareTo(indice(b.key));

        if (comparacao != 0) return comparacao;

        return a.key.compareTo(b.key);
      });

    return Map.fromEntries(entries);
  }

  BoxDecoration _cardDecoration({Color color = _surface, double radius = 16}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 700;

    return ColoredBox(
      color: _background,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _presencasFuture,
        builder: (context, snapshot) {
          final carregando =
              snapshot.connectionState == ConnectionState.waiting;

          final response = snapshot.data;
          final turmas = response?['turmas'] is List
              ? response!['turmas'] as List
              : <dynamic>[];

          final grupos = _agruparTurmasPorDia(turmas);

          final todasTurmas = grupos.values.expand((grupo) => grupo).toList();

          final comParticipantes = todasTurmas
              .where(_possuiParticipantes)
              .toList();

          final semParticipantes = todasTurmas
              .where((turma) => !_possuiParticipantes(turma))
              .toList();

          final diasDisponiveis = todasTurmas
              .map(_diaTurma)
              .where((dia) => dia.isNotEmpty)
              .toSet()
              .toList();

          final diaSelecionado = diasDisponiveis.contains(_diaFiltro)
              ? _diaFiltro
              : null;

          final horariosDisponiveis =
              todasTurmas
                  .where(
                    (turma) =>
                        diaSelecionado == null ||
                        _diaTurma(turma) == diaSelecionado,
                  )
                  .map(_horarioTurma)
                  .where((horario) => horario.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();

          final horarioSelecionado =
              horariosDisponiveis.contains(_horarioFiltro)
              ? _horarioFiltro
              : null;

          final turmasFiltradas =
              (_comParticipantes ? comParticipantes : semParticipantes).where((
                turma,
              ) {
                return (diaSelecionado == null ||
                        _diaTurma(turma) == diaSelecionado) &&
                    (horarioSelecionado == null ||
                        _horarioTurma(turma) == horarioSelecionado);
              }).toList();

          final gruposFiltrados = _agruparTurmasPorDia(turmasFiltradas);

          final totalAlunos = todasTurmas.fold<int>(
            0,
            (total, turma) =>
                total +
                _usuarios(turma)
                    .where(
                      (usuario) => usuario['status_matricula'] != 'cancelada',
                    )
                    .length,
          );

          final totalVagas = todasTurmas.fold<int>(
            0,
            (total, turma) =>
                total + _inteiro(turma['vagas_totais'], fallback: 4),
          );

          return RefreshIndicator(
            color: _accentColor,
            onRefresh: _recarregar,
            child: SingleChildScrollView(
              key: const PageStorageKey('rolagem-turmas'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: width < 400 ? 12 : (mobile ? 16 : 28),
                vertical: mobile ? 20 : 28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.integrado) _buildHeader(mobile),
                      const SizedBox(height: 26),
                      _buildIndicadores(
                        turmas: todasTurmas.length,
                        alunos: totalAlunos,
                        vagas: totalVagas,
                        dias: grupos.length,
                      ),
                      const SizedBox(height: 28),
                      _buildAbasTurmas(
                        comParticipantes.length,
                        semParticipantes.length,
                      ),
                      const SizedBox(height: 16),
                      _buildFiltrosTurmas(
                        diasDisponiveis,
                        horariosDisponiveis,
                        diaSelecionado,
                        horarioSelecionado,
                      ),
                      const SizedBox(height: 28),
                      _buildSectionHeader(),
                      const SizedBox(height: 16),
                      if (carregando && response == null)
                        _buildLoading()
                      else if (snapshot.hasError)
                        _buildErro(snapshot.error)
                      else if (gruposFiltrados.isEmpty)
                        _buildVazio()
                      else
                        ...gruposFiltrados.entries.map(
                          (entry) => _buildDiaCard(entry.key, entry.value),
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(bool mobile) {
    final titulo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'GEST\u00c3O DE TURMAS',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.7,
            color: _accentColor,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'Turmas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: mobile ? 30 : 42,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Gerencie os cronogramas, participantes e presen\u00e7as das turmas.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.6,
            color: _textSecondary,
          ),
        ),
      ],
    );

    final atualizar = OutlinedButton.icon(
      onPressed: _recarregar,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Atualizar'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _accentColor,
        side: const BorderSide(color: _border),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [titulo, const SizedBox(height: 18), atualizar],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: titulo),
        const SizedBox(width: 20),
        atualizar,
      ],
    );
  }

  Widget _buildIndicadores({
    required int turmas,
    required int alunos,
    required int vagas,
    required int dias,
  }) {
    final indicadores = [
      _PresencaIndicador(
        'Turmas cadastradas',
        turmas,
        Icons.groups_outlined,
        _accentColor,
        _accentSoft,
      ),
      _PresencaIndicador(
        'Alunos matriculados',
        alunos,
        Icons.people_outline_rounded,
        _successColor,
        _successSoft,
      ),
      _PresencaIndicador(
        'Vagas disponíveis',
        (vagas - alunos).clamp(0, vagas),
        Icons.person_add_alt_outlined,
        _warningColor,
        _warningSoft,
      ),
      _PresencaIndicador(
        'Dias de atendimento',
        dias,
        Icons.calendar_month_outlined,
        _accentColor,
        _accentSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1000 ? 4 : 2;
        final gap = width < 400 ? 10.0 : 14.0;
        final cardWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: indicadores.map((item) {
            return SizedBox(
              width: cardWidth,
              child: Container(
                constraints: const BoxConstraints(minHeight: 145),
                padding: const EdgeInsets.all(17),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: item.background,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(item.icon, size: 21, color: item.color),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      '${item.value}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.label,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildAbasTurmas(int com, int sem) {
    Widget aba(bool possui, String titulo, int total, IconData icon) {
      final selecionada = _comParticipantes == possui;

      return Expanded(
        child: Material(
          color: selecionada ? _accentSoft : _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: selecionada ? _accentColor : _border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() {
              _comParticipantes = possui;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: _accentColor, size: 18),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      titulo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _accentColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: selecionada ? _surface : _accentSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$total',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        aba(true, 'Com participantes', com, Icons.groups_outlined),
        const SizedBox(width: 10),
        aba(false, 'Sem participantes', sem, Icons.person_off_outlined),
      ],
    );
  }

  Widget _buildFiltrosTurmas(
    List<String> dias,
    List<String> horarios,
    String? diaSelecionado,
    String? horarioSelecionado,
  ) {
    Widget campo({
      required String titulo,
      required String todos,
      required List<String> opcoes,
      required String? valor,
      required IconData icon,
      required ValueChanged<String?> onChanged,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: DropdownButtonFormField<String>(
              key: ValueKey('$titulo-${valor ?? ''}-${opcoes.join('|')}'),
              initialValue: valor ?? '',
              isExpanded: true,
              dropdownColor: _surface,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _accentColor,
              ),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: _textPrimary,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: _surface,
                prefixIcon: Icon(icon, size: 18, color: _accentColor),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _accentColor),
                ),
              ),
              items: [
                DropdownMenuItem<String>(value: '', child: Text(todos)),
                ...opcoes.map(
                  (opcao) => DropdownMenuItem<String>(
                    value: opcao,
                    child: Text(opcao, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) => onChanged(value == '' ? null : value),
            ),
          ),
        ],
      );
    }

    final dia = campo(
      titulo: 'Dia da semana',
      todos: 'Todos os dias',
      opcoes: dias,
      valor: diaSelecionado,
      icon: Icons.calendar_today_outlined,
      onChanged: (value) => setState(() {
        _diaFiltro = value;
        _horarioFiltro = null;
      }),
    );

    final horario = campo(
      titulo: 'Hor\u00e1rio',
      todos: 'Todos os hor\u00e1rios',
      opcoes: horarios,
      valor: horarioSelecionado,
      icon: Icons.schedule_outlined,
      onChanged: (value) => setState(() {
        _horarioFiltro = value;
      }),
    );

    final limpar = SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: diaSelecionado == null && horarioSelecionado == null
            ? null
            : () => setState(() {
                _diaFiltro = null;
                _horarioFiltro = null;
              }),
        icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
        label: const Text('Limpar filtros'),
        style: OutlinedButton.styleFrom(
          foregroundColor: _accentColor,
          side: const BorderSide(color: _border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(radius: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                dia,
                const SizedBox(height: 14),
                horario,
                const SizedBox(height: 14),
                limpar,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: dia),
              const SizedBox(width: 14),
              Expanded(child: horario),
              const SizedBox(width: 14),
              Padding(padding: const EdgeInsets.only(bottom: 4), child: limpar),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _accentSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            size: 21,
            color: _accentColor,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Controle de frequência',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: _textPrimary,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Selecione a presença e a observação de cada aluno',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80),
      decoration: _cardDecoration(),
      child: const Center(
        child: CircularProgressIndicator(color: _accentColor, strokeWidth: 2.5),
      ),
    );
  }

  Widget _buildErro(Object? erro) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: _dangerColor,
            size: 40,
          ),
          const SizedBox(height: 14),
          const Text(
            'Não foi possível carregar as presenças',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$erro',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Tentar novamente'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVazio() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      decoration: _cardDecoration(),
      child: const Column(
        children: [
          Icon(Icons.people_outline_rounded, size: 48, color: _accentColor),
          SizedBox(height: 18),
          Text(
            'Nenhuma turma encontrada',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Nenhuma turma corresponde aos filtros e \u00e0 aba selecionada.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiaCard(String dia, List<Map<String, dynamic>> turmas) {
    final mobile = MediaQuery.sizeOf(context).width < 700;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(mobile ? 15 : 20),
            decoration: const BoxDecoration(
              color: _surfaceSoft,
              border: Border(bottom: BorderSide(color: _border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _accentSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.today_outlined,
                    color: _accentColor,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dia,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${turmas.length} ${turmas.length == 1 ? 'turma cadastrada' : 'turmas cadastradas'}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(mobile ? 12 : 20),
            child: Column(
              children: turmas.map((turma) {
                return _TurmaPresencaCard(
                  key: ValueKey(
                    '${_texto(turma['id'])}-${_texto(turma['nome'])}',
                  ),
                  turma: turma,
                  onCronograma: () => _verCronogramaTurma(turma),
                  onHistorico: () => _abrirHistoricoTurma(turma),
                  onEncerrar: () => _confirmarEncerrarTurma(turma),
                  onSalvar: (usuarios) => _salvarPresencas(turma, usuarios),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _salvarPresencas(
    Map<String, dynamic> turma,
    List<Map<String, dynamic>> usuarios,
  ) async {
    final chave = _texto(turma['id'], fallback: _texto(turma['nome']));

    if (_turmasSalvando.contains(chave)) return false;

    _turmasSalvando.add(chave);

    try {
      final now = DateTime.now();

      final dataStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final presencas = usuarios.map((usuario) {
        return {
          'matriculaId': usuario['matricula_id'],
          'status': usuario['presenca_status'] ?? 'falta',
          'observacao': usuario['observacao_semanal'],
        };
      }).toList();

      await AuthService().salvarPresencasEmLote(presencas, dataStr);

      if (!mounted) return false;

      ToastService.showSuccess(context, 'Presenças salvas com sucesso!');

      return true;
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, 'Erro ao salvar presenças: $e');
      }

      return false;
    } finally {
      _turmasSalvando.remove(chave);
    }
  }

  String _formatarCpf(String cpf) {
    if (cpf.isEmpty) return 'Não informado';

    final numeros = cpf.replaceAll(RegExp(r'[^\d]'), '');

    if (numeros.length == 11) {
      return '${numeros.substring(0, 3)}.${numeros.substring(3, 6)}.${numeros.substring(6, 9)}-${numeros.substring(9)}';
    }

    return cpf;
  }

  Future<void> _verCronogramaTurma(Map<String, dynamic> turma) async {
    final id = _inteiro(turma['id']);
    if (turma['cronograma_editavel'] != true || id <= 0) return;
    await abrirCronogramaTurma(
      context,
      turmaId: id,
      nome: _texto(turma['nome']),
      onAlterado: () {
        if (mounted) _recarregar();
      },
    );
  }

  void _abrirHistoricoTurma(Map<String, dynamic> turma) {
    showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final size = MediaQuery.sizeOf(dialogContext);
        final mobile = size.width < 700;

        return AppModal(
          maxWidth: 1100,
          maxHeightFactor: 1.0,
          insetPadding: EdgeInsets.symmetric(
            horizontal: mobile ? 10 : 24,
            vertical: 20,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 1100,
              maxHeight: size.height * 0.88,
            ),
            child: SizedBox(
              width: 1100,
              child: HistoricoTurmaModal(
                turmaNome: _texto(turma['nome']),
                upaNome: 'Pronto Atendimento Alto Ipiranga',
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmarEncerrarTurma(Map<String, dynamic> turma) async {
    String? tipoSelecionado;
    bool isLoading = false;
    final motivoController = TextEditingController();

    await showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setModalState) {
            final size = MediaQuery.sizeOf(dialogContext);
            final compact = size.width < 450;

            return AppModal(
              maxWidth: 460,
              maxHeightFactor: 1.0,
              insetPadding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 24,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(compact ? 18 : 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ModalHeader(
                        icon: Icons.warning_amber_rounded,
                        title: 'Encerrar turma',
                        subtitle: 'Finalização das atividades',
                        closeEnabled: !isLoading,
                        onClose: () => Navigator.of(dialogContext).pop(),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: _cardDecoration(
                          color: _surfaceSoft,
                          radius: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TURMA SELECIONADA',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                                color: _textSecondary,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _texto(turma['nome']),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Selecione o tipo de encerramento',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildOpcaoEncerramento(
                        titulo: 'Turma concluída',
                        descricao: 'O programa foi finalizado com sucesso.',
                        valor: 'concluida',
                        selecionado: tipoSelecionado,
                        icon: Icons.check_circle_outline_rounded,
                        cor: _successColor,
                        habilitado: !isLoading,
                        onTap: () {
                          setModalState(() => tipoSelecionado = 'concluida');
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildOpcaoEncerramento(
                        titulo: 'Turma cancelada',
                        descricao: 'O programa foi interrompido antes do fim.',
                        valor: 'cancelada',
                        selecionado: tipoSelecionado,
                        icon: Icons.cancel_outlined,
                        cor: _dangerColor,
                        habilitado: !isLoading,
                        onTap: () {
                          setModalState(() => tipoSelecionado = 'cancelada');
                        },
                      ),
                      if (tipoSelecionado == 'cancelada') ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Motivo do cancelamento',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: motivoController,
                          minLines: 3,
                          maxLines: 4,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => setModalState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Descreva o motivo do cancelamento...',
                            hintStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: _textSecondary,
                            ),
                            filled: true,
                            fillColor: _surface,
                            contentPadding: const EdgeInsets.all(14),
                            counterStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: _border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: _border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: _accentColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: ModalActionButton(
                              onPressed: isLoading
                                  ? null
                                  : () => Navigator.pop(dialogContext),
                              label: 'Cancelar',
                              icon: Icons.close,
                              variant: ModalButtonVariant.secondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ModalActionButton(
                              onPressed:
                                  tipoSelecionado == null ||
                                      isLoading ||
                                      (tipoSelecionado == 'cancelada' &&
                                          motivoController.text.trim().isEmpty)
                                  ? null
                                  : () async {
                                      setModalState(() => isLoading = true);

                                      final sucesso = await _encerrarTurma(
                                        turma,
                                        tipoSelecionado!,
                                        motivoController.text.trim(),
                                      );

                                      if (!dialogContext.mounted) {
                                        return;
                                      }

                                      if (sucesso) {
                                        Navigator.pop(dialogContext);
                                      } else {
                                        setModalState(() => isLoading = false);
                                      }
                                    },
                              label: tipoSelecionado == 'concluida'
                                  ? 'Concluir'
                                  : 'Cancelar turma',
                              icon: Icons.check,
                              variant: tipoSelecionado == 'concluida'
                                  ? ModalButtonVariant.success
                                  : ModalButtonVariant.danger,
                              loading: isLoading,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    motivoController.dispose();
  }

  Widget _buildOpcaoEncerramento({
    required String titulo,
    required String descricao,
    required String valor,
    required String? selecionado,
    required IconData icon,
    required Color cor,
    required bool habilitado,
    required VoidCallback onTap,
  }) {
    final ativo = selecionado == valor;

    return InkWell(
      onTap: habilitado ? onTap : null,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ativo ? cor.withValues(alpha: 0.06) : _surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: ativo ? cor : _border,
            width: ativo ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: cor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    descricao,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      height: 1.5,
                      color: _textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              ativo
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: ativo ? cor : _textSecondary,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _encerrarTurma(
    Map<String, dynamic> turma,
    String tipoEncerramento,
    String motivoEncerramento,
  ) async {
    try {
      await AuthService().encerrarTurma(
        widget.upaId,
        turma['nome'],
        tipoEncerramento,
        motivoEncerramento,
      );

      if (!mounted) return false;

      ToastService.showSuccess(context, 'Turma encerrada com sucesso!');

      await _recarregar();

      return true;
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, 'Erro ao encerrar turma: $e');
      }

      return false;
    }
  }
}

class _TurmaPresencaCard extends StatefulWidget {
  final Map<String, dynamic> turma;
  final VoidCallback onCronograma;
  final VoidCallback onHistorico;
  final VoidCallback onEncerrar;
  final Future<bool> Function(List<Map<String, dynamic>>) onSalvar;

  const _TurmaPresencaCard({
    super.key,
    required this.turma,
    required this.onCronograma,
    required this.onHistorico,
    required this.onEncerrar,
    required this.onSalvar,
  });

  @override
  State<_TurmaPresencaCard> createState() => _TurmaPresencaCardState();
}

class _TurmaPresencaCardState extends State<_TurmaPresencaCard> {
  static const Color _surface = Colors.white;
  static const Color _surfaceSoft = Color(0xFFF7F8FA);
  static const Color _border = Color(0xFFE4E0D6);
  static const Color _accentColor = Color(0xFF426E8C);
  static const Color _accentSoft = Color(0xFFE1EDF6);
  static const Color _textPrimary = Color(0xFF333333);
  static const Color _textSecondary = Color(0xFF667078);
  static const Color _successColor = Color(0xFF397C69);
  static const Color _dangerColor = Color(0xFFC65D47);
  static const Color _warningColor = Color(0xFFD97706);

  late List<Map<String, dynamic>> _usuarios;
  bool _salvando = false;
  bool _expandido = true;

  List<Map<String, dynamic>> get _ativos {
    return _usuarios
        .where((usuario) => usuario['status_matricula'] != 'cancelada')
        .toList();
  }

  bool get _todosPresentes {
    return _ativos.isNotEmpty &&
        _ativos.every((usuario) => usuario['presenca_status'] == 'presente');
  }

  void _marcarTodosPresentes() {
    if (_salvando || _ativos.isEmpty) return;

    setState(() {
      for (final usuario in _ativos) {
        usuario['presenca_status'] = 'presente';
      }
    });
  }

  List<Map<String, dynamic>> get _aulas {
    return (widget.turma['aulas'] as List? ?? [])
        .whereType<Map>()
        .map((aula) => Map<String, dynamic>.from(aula))
        .toList();
  }

  DateTime? _dataAula(Map<String, dynamic> aula) {
    final data = DateTime.tryParse(_texto(aula['data']));

    if (data == null) return null;

    final horario = _texto(
      aula['horario'],
      fallback: _texto(widget.turma['horario']),
    );

    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(horario);

    return DateTime(
      data.year,
      data.month,
      data.day,
      int.tryParse(match?.group(1) ?? '') ?? 0,
      int.tryParse(match?.group(2) ?? '') ?? 0,
    );
  }

  Map<String, dynamic>? get _proximaAula {
    final agora = DateTime.now();

    final futuras = _aulas.where((aula) {
      final data = _dataAula(aula);
      return data != null && !data.isBefore(agora);
    }).toList();

    futuras.sort((a, b) => _dataAula(a)!.compareTo(_dataAula(b)!));

    return futuras.isEmpty ? null : futuras.first;
  }

  @override
  void initState() {
    super.initState();
    _sincronizarUsuarios();
  }

  @override
  void didUpdateWidget(covariant _TurmaPresencaCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.turma, widget.turma)) {
      _sincronizarUsuarios();
    }
  }

  void _sincronizarUsuarios() {
    final lista = widget.turma['usuarios'];

    _usuarios = lista is List
        ? lista
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : [];
  }

  String _texto(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _formatarCpf(String cpf) {
    if (cpf.isEmpty) return 'Não informado';

    final numeros = cpf.replaceAll(RegExp(r'[^\d]'), '');

    if (numeros.length == 11) {
      return '${numeros.substring(0, 3)}.${numeros.substring(3, 6)}.${numeros.substring(6, 9)}-${numeros.substring(9)}';
    }

    return cpf;
  }

  bool get _podeSalvar {
    final ativos = _usuarios
        .where((usuario) => usuario['status_matricula'] != 'cancelada')
        .toList();

    return ativos.isNotEmpty &&
        ativos.every((usuario) {
          final status = usuario['presenca_status'];
          return status == 'presente' || status == 'falta';
        });
  }

  int get _marcados {
    return _usuarios.where((usuario) {
      if (usuario['status_matricula'] == 'cancelada') return false;

      final status = usuario['presenca_status'];
      return status == 'presente' || status == 'falta';
    }).length;
  }

  Future<void> _salvar() async {
    if (_salvando || !_podeSalvar) return;

    setState(() => _salvando = true);

    await widget.onSalvar(
      _usuarios
          .where((usuario) => usuario['status_matricula'] != 'cancelada')
          .toList(),
    );

    if (!mounted) return;

    setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 700;
    final nome = _texto(widget.turma['nome'], fallback: 'Turma');
    final totalAtivos = _usuarios
        .where((usuario) => usuario['status_matricula'] != 'cancelada')
        .length;
    final vagas =
        int.tryParse(widget.turma['vagas_totais']?.toString() ?? '') ?? 4;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(mobile ? 14 : 18),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 560;

                final identificacao = Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _accentSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.groups_outlined,
                        size: 21,
                        color: _accentColor,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nome,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$totalAtivos/$vagas vagas ocupadas',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final progresso = _buildProgresso();

                final expandir = IconButton(
                  tooltip: _expandido ? 'Recolher turma' : 'Expandir turma',
                  onPressed: () => setState(() {
                    _expandido = !_expandido;
                  }),
                  color: _accentColor,
                  icon: AnimatedRotation(
                    turns: _expandido ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: identificacao),
                          expandir,
                        ],
                      ),
                      const SizedBox(height: 15),
                      progresso,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: identificacao),
                    const SizedBox(width: 18),
                    SizedBox(width: 180, child: progresso),
                    const SizedBox(width: 10),
                    expandir,
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              mobile ? 12 : 18,
              0,
              mobile ? 12 : 18,
              14,
            ),
            child: _buildResumoCronograma(),
          ),
          if (_expandido) ...[
            const Divider(color: _border, height: 1),
            Padding(
              padding: EdgeInsets.all(mobile ? 12 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_ativos.isNotEmpty) ...[
                    _buildAcaoTodosPresentes(),
                    const SizedBox(height: 12),
                  ],
                  if (_usuarios.isEmpty)
                    _buildSemAlunos()
                  else if (mobile)
                    _buildListaMobile()
                  else
                    _buildTabelaDesktop(),
                  const SizedBox(height: 16),
                  _buildAcoes(),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAcaoTodosPresentes() {
    return Align(
      alignment: Alignment.centerRight,
      child: OutlinedButton.icon(
        onPressed: _salvando || _todosPresentes ? null : _marcarTodosPresentes,
        icon: const Icon(Icons.done_all_rounded, size: 18),
        label: Text(
          _todosPresentes ? 'Todos presentes' : 'Marcar todos como presentes',
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _successColor,
          disabledForegroundColor: _successColor.withValues(alpha: 0.65),
          side: BorderSide(color: _successColor.withValues(alpha: 0.35)),
          backgroundColor: const Color(0xFFE7F2EC),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildResumoCronograma() {
    final aulas = _aulas;
    final proxima = _proximaAula;
    final pendente = aulas.isEmpty;
    final cor = pendente ? _warningColor : _accentColor;

    String titulo;
    String descricao;

    if (pendente) {
      titulo = 'Cronograma pendente';
      descricao = 'Nenhuma aula cadastrada para esta turma.';
    } else if (proxima == null) {
      titulo = 'Nenhuma aula futura';
      descricao = '${aulas.length} aulas cadastradas.';
    } else {
      final data = _dataAula(proxima)!;
      final dia = data.day.toString().padLeft(2, '0');
      final mes = data.month.toString().padLeft(2, '0');
      final hora = data.hour.toString().padLeft(2, '0');
      final minuto = data.minute.toString().padLeft(2, '0');
      final numero = _texto(proxima['numero_aula'], fallback: '-');

      titulo = 'Pr\u00f3xima aula';
      descricao =
          'Aula $numero \u00b7 $dia/$mes/${data.year} \u00e0s $hora:$minuto';
    }

    final informacao = Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            pendente
                ? Icons.event_busy_outlined
                : Icons.event_available_outlined,
            color: cor,
            size: 19,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: cor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                descricao,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.4,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final acao = TextButton.icon(
      onPressed: widget.turma['cronograma_editavel'] == true
          ? widget.onCronograma
          : null,
      icon: Icon(
        pendente ? Icons.add_rounded : Icons.calendar_month_outlined,
        size: 16,
      ),
      label: Text(pendente ? 'Cadastrar aulas' : 'Gerenciar cronograma'),
      style: TextButton.styleFrom(
        foregroundColor: cor,
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pendente ? const Color(0xFFFFF8ED) : _surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: pendente ? _warningColor.withValues(alpha: 0.22) : _border,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 450) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                informacao,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: acao),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: informacao),
              const SizedBox(width: 12),
              acao,
            ],
          );
        },
      ),
    );
  }

  Widget _buildProgresso() {
    final total = _usuarios
        .where((usuario) => usuario['status_matricula'] != 'cancelada')
        .length;
    final progresso = total == 0 ? 0.0 : _marcados / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Presenças preenchidas',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  color: _textSecondary,
                ),
              ),
            ),
            Text(
              '$_marcados/$total',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _accentColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progresso,
            minHeight: 6,
            backgroundColor: _accentSoft,
            valueColor: const AlwaysStoppedAnimation<Color>(_successColor),
          ),
        ),
      ],
    );
  }

  Widget _buildSemAlunos() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: const Column(
        children: [
          Icon(Icons.person_off_outlined, size: 32, color: _textSecondary),
          SizedBox(height: 10),
          Text(
            'Nenhum participante nesta turma',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListaMobile() {
    return Column(
      children: _usuarios.map((usuario) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _accentSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: _accentColor,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          _texto(usuario['nome_completo'], fallback: 'Aluno'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          _formatarCpf(_texto(usuario['cpf'])),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 270;

                  if (compact) {
                    return Column(
                      children: [
                        _buildCampoPresenca(usuario),
                        const SizedBox(height: 10),
                        _buildCampoObservacao(usuario),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildCampoPresenca(usuario)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildCampoObservacao(usuario)),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTabelaDesktop() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            color: _surfaceSoft,
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'ALUNO / CPF',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: _textSecondary,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Text(
                    'PRESENÇA',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: _textSecondary,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Text(
                    'OBSERVAÇÃO',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: _textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ..._usuarios.asMap().entries.map((entry) {
            final usuario = entry.value;
            final ultimo = entry.key == _usuarios.length - 1;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: ultimo
                    ? null
                    : const Border(bottom: BorderSide(color: _border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          _texto(usuario['nome_completo'], fallback: 'Aluno'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        SelectableText(
                          _formatarCpf(_texto(usuario['cpf'])),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: usuario['status_matricula'] == 'cancelada'
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8ECEA),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFEBD0CB),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.cancel_outlined,
                                      size: 15,
                                      color: _dangerColor,
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Cancelado',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _dangerColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Respons\u00e1vel: ${_texto(usuario['cancelado_por_nome'], fallback: 'N\u00e3o identificado')}',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _dangerColor,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _texto(
                                    usuario['motivo_encerramento'],
                                    fallback: 'Matrícula cancelada.',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10,
                                    color: _textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _buildCampoPresenca(
                                  usuario,
                                  mostrarLabel: false,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildCampoObservacao(
                                  usuario,
                                  mostrarLabel: false,
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCampoPresenca(
    Map<String, dynamic> usuario, {
    bool mostrarLabel = true,
  }) {
    final status = _texto(usuario['presenca_status'], fallback: 'nenhum');

    const options = {
      'nenhum': 'Selecionar',
      'presente': 'Presente',
      'falta': 'Falta',
    };

    final valor = options.containsKey(status) ? status : 'nenhum';

    final cor = valor == 'presente'
        ? _successColor
        : valor == 'falta'
        ? _dangerColor
        : _textSecondary;

    return _buildDropdown(
      label: mostrarLabel ? 'Presença' : null,
      value: valor,
      options: options,
      color: cor,
      onChanged: _salvando || usuario['status_matricula'] == 'cancelada'
          ? null
          : (value) {
              setState(() {
                usuario['presenca_status'] = value == 'nenhum' ? null : value;
              });
            },
    );
  }

  Widget _buildCampoObservacao(
    Map<String, dynamic> usuario, {
    bool mostrarLabel = true,
  }) {
    final observacao = _texto(usuario['observacao_semanal']);

    const options = {
      '': 'Selecionar',
      '1- Está fumando': 'Fumando',
      '2- Sem fumar': 'Sem fumar',
    };

    final valor = options.containsKey(observacao) ? observacao : '';

    final cor = valor == '1- Está fumando'
        ? _warningColor
        : valor == '2- Sem fumar'
        ? _accentColor
        : _textSecondary;

    return _buildDropdown(
      label: mostrarLabel ? 'Observação' : null,
      value: valor,
      options: options,
      color: cor,
      onChanged: _salvando || usuario['status_matricula'] == 'cancelada'
          ? null
          : (value) {
              setState(() {
                usuario['observacao_semanal'] = value == '' ? null : value;
              });
            },
    );
  }

  Widget _buildDropdown({
    required String? label,
    required String value,
    required Map<String, String> options,
    required Color color,
    required ValueChanged<String?>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 7),
        ],
        DropdownButtonFormField<String>(
          key: ValueKey(value),
          initialValue: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 19),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: color.withValues(alpha: 0.06),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 13,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: _border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: _accentColor),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: _border),
            ),
          ),
          items: options.entries.map((entry) {
            return DropdownMenuItem<String>(
              value: entry.key,
              child: Text(
                entry.value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _textPrimary,
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildAcoes() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 470;

        final opcoes = PopupMenuButton<String>(
          tooltip: 'Opções da turma',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: const BorderSide(color: _border),
          ),
          onSelected: (value) {
            switch (value) {
              case 'historico':
                widget.onHistorico();
                break;
              case 'encerrar':
                widget.onEncerrar();
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem<String>(
              value: 'historico',
              child: Row(
                children: [
                  Icon(Icons.history_rounded, color: _accentColor, size: 19),
                  SizedBox(width: 12),
                  Text('Histórico'),
                ],
              ),
            ),
            PopupMenuDivider(),
            PopupMenuItem<String>(
              value: 'encerrar',
              child: Row(
                children: [
                  Icon(Icons.cancel_outlined, color: _dangerColor, size: 19),
                  SizedBox(width: 12),
                  Text('Encerrar turma', style: TextStyle(color: _dangerColor)),
                ],
              ),
            ),
          ],
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFE1EDF6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFB8CEDF)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.more_horiz_rounded, color: _accentColor, size: 18),
                SizedBox(width: 7),
                Text(
                  'Opções',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _accentColor,
                  ),
                ),
                SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _accentColor,
                  size: 18,
                ),
              ],
            ),
          ),
        );

        final salvar = ElevatedButton.icon(
          onPressed: _salvando || !_podeSalvar ? null : _salvar,
          icon: _salvando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: Text(_salvando ? 'Salvando...' : 'Marcar presenças'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _successColor,
            foregroundColor: Colors.white,
            disabledBackgroundColor: ButtonStates.disabledBackground,
            disabledForegroundColor: ButtonStates.disabledForeground,
            elevation: 0,
            minimumSize: const Size(0, 44),
            maximumSize: const Size(double.infinity, 44),
            fixedSize: const Size.fromHeight(44),
            visualDensity: VisualDensity.standard,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

        if (compact) {
          return Row(
            children: [
              opcoes,
              const SizedBox(width: 10),
              Expanded(child: salvar),
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [opcoes, const SizedBox(width: 12), salvar],
        );
      },
    );
  }
}

class _PresencaIndicador {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  const _PresencaIndicador(
    this.label,
    this.value,
    this.icon,
    this.color,
    this.background,
  );
}

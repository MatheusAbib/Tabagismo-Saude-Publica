import 'package:tabagismo_app/widgets/shared/frequencia_modal.dart';
import 'package:tabagismo_app/widgets/enfermeira/enfermeira_prontuario_widget.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/acompanhamento_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';

Future<void> abrirFichaPaciente(
  BuildContext context, {
  required int usuarioId,
  required String usuarioNome,
}) {
  return showBlurGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar ficha do paciente',
    barrierColor: ModalBlur.barrierColor,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) {
      final tamanho = MediaQuery.sizeOf(context);
      final largura = tamanho.width < 760
          ? tamanho.width
          : (tamanho.width * 0.90).clamp(0.0, 1500.0).toDouble();

      return Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: largura,
          height: tamanho.height,
          child: ClipRect(
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: Size(largura, tamanho.height)),
              child: AdminUsuarioDetalhesScreen(
                usuarioId: usuarioId,
                usuarioNome: usuarioNome,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              ),
            ),
        child: child,
      );
    },
  );
}

class AdminUsuarioDetalhesScreen extends StatefulWidget {
  final int usuarioId;
  final String usuarioNome;

  const AdminUsuarioDetalhesScreen({
    super.key,
    required this.usuarioId,
    required this.usuarioNome,
  });

  @override
  State<AdminUsuarioDetalhesScreen> createState() =>
      _AdminUsuarioDetalhesScreenState();
}

class _AdminUsuarioDetalhesScreenState
    extends State<AdminUsuarioDetalhesScreen> {
  static const Color _background = Color(0xFFFEFDFC);
  static const Color _surface = Colors.white;
  static const Color _surfaceSoft = Color(0xFFF7F8FA);
  static const Color _border = Color(0xFFE4E0D6);
  static const Color _accent = Color(0xFF426E8C);
  static const Color _accentSoft = Color(0xFFEAF2F7);
  static const Color _primary = Color(0xFF333333);
  static const Color _secondary = Color(0xFF667078);
  static const Color _success = Color(0xFF2F7A63);
  static const Color _warning = Color(0xFFC58A3C);
  static const Color _danger = Color(0xFFC76A62);
  static const Color _purple = Color(0xFF8564A7);

  bool _isLoading = true;
  int _abaSelecionada = 0;
  bool _atualizandoMatricula = false;
  bool _finalizandoAcompanhamento = false;
  String? _erro;

  Map<String, dynamic>? _usuario;
  Map<String, dynamic>? _matricula;
  Map<String, dynamic>? _acompanhamento;
  List<Map<String, dynamic>> _acompanhamentos = [];
  List<Map<String, dynamic>> _matriculas = [];
  List<Map<String, dynamic>> _turmasConcluidas = [];
  List<Map<String, dynamic>> _sintomas = [];

  final Map<String, bool> _seriesVisiveis = {
    'Ansiedade': true,
    'Irritabilidade': true,
    'Insônia': true,
    'Fome': true,
    'Concentração': true,
    'Vontade de fumar': true,
  };

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _erro = null;
    });

    try {
      final response = await AuthService().getUsuarioDetalhesEnfermeira(
        widget.usuarioId,
      );

      if (!mounted) return;

      setState(() {
        _usuario = response['usuario'] is Map
            ? Map<String, dynamic>.from(response['usuario'])
            : null;

        _matricula = response['matricula'] is Map
            ? Map<String, dynamic>.from(response['matricula'])
            : null;

        _acompanhamento = response['acompanhamento'] is Map
            ? Map<String, dynamic>.from(response['acompanhamento'])
            : null;

        _acompanhamentos = _converterLista(response['acompanhamentos']);
        _matriculas = _converterLista(response['matriculas']);
        _turmasConcluidas = _converterLista(response['turmas_concluidas']);

        final matriculaAtual = _matriculas.where(
          (item) =>
              item['data_encerramento'] == null &&
              ['matriculado', 'em_espera'].contains(item['status']),
        );

        if (matriculaAtual.isNotEmpty) {
          _matricula = matriculaAtual.first;
        }

        _sintomas = response['sintomas'] is List
            ? (response['sintomas'] as List)
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : [];

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível carregar os dados do paciente.';
        _isLoading = false;
      });

      ToastService.showError(
        context,
        'Não foi possível carregar a ficha do paciente.',
      );
    }
  }

  List<Map<String, dynamic>> _converterLista(dynamic valor) {
    if (valor is! List) return [];

    return valor
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _situacaoAssistencial(dynamic status) {
    switch (status) {
      case 'em_tratamento':
        return 'Em tratamento';
      case 'pos_tratamento':
        return 'Pós-tratamento';
      case 'encerrado':
        return 'Encerrado';
      case 'interrompido':
        return 'Interrompido';
      default:
        return 'Sem vínculo registrado';
    }
  }

  Color _corAssistencial(dynamic status) {
    switch (status) {
      case 'em_tratamento':
        return _success;
      case 'pos_tratamento':
        return _purple;
      case 'encerrado':
        return _accent;
      case 'interrompido':
        return _danger;
      default:
        return _secondary;
    }
  }

  String _origemInicio(dynamic origem) {
    switch (origem) {
      case 'confirmacao_matricula':
        return 'Confirmação da matrícula';
      case 'primeiro_registro':
        return 'Primeiro registro disponível';
      default:
        return 'Origem não identificada';
    }
  }

  bool get _podeAlocarMatricula {
    return _matricula?['status'] == 'em_espera' &&
        _matricula?['data_encerramento'] == null &&
        !_acompanhamentos.any(
          (item) =>
              item['data_encerramento'] == null &&
              ['em_tratamento', 'pos_tratamento'].contains(item['status']),
        );
  }

  String _valor(dynamic value) {
    if (value == null) return 'Não informado';

    final text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return 'Não informado';
    }

    return text;
  }

  String _formatarData(dynamic data) {
    if (data == null) return 'Não informado';

    final text = data.toString().trim();

    if (text.isEmpty) return 'Não informado';

    final date = DateTime.tryParse(text);

    if (date == null) return text;

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatarTelefone(dynamic telefone) {
    final original = _valor(telefone);

    if (original == 'Não informado') return original;

    final limpo = original.replaceAll(RegExp(r'[^\d]'), '');

    if (limpo.length == 11) {
      return '(${limpo.substring(0, 2)}) '
          '${limpo.substring(2, 7)}-${limpo.substring(7)}';
    }

    if (limpo.length == 10) {
      return '(${limpo.substring(0, 2)}) '
          '${limpo.substring(2, 6)}-${limpo.substring(6)}';
    }

    return original;
  }

  String _formatarCpf(dynamic cpf) {
    final original = _valor(cpf);

    if (original == 'Não informado') return original;

    final limpo = original.replaceAll(RegExp(r'[^\d]'), '');

    if (limpo.length != 11) return original;

    return '${limpo.substring(0, 3)}.'
        '${limpo.substring(3, 6)}.'
        '${limpo.substring(6, 9)}-${limpo.substring(9)}';
  }

  double _numero(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int? _inteiro(dynamic value) {
    if (value is int) return value;

    return int.tryParse(value?.toString() ?? '');
  }

  Future<void> _alocarTurma(String opcao) async {
    if (!_podeAlocarMatricula || _atualizandoMatricula) return;

    final turmaEscolhida = opcao == 'primeira'
        ? _matricula!['turma_horario']
        : _matricula!['segunda_opcao_turma'];

    final matriculaId = _inteiro(_matricula!['id']);

    if (matriculaId == null ||
        turmaEscolhida == null ||
        turmaEscolhida.toString().trim().isEmpty) {
      ToastService.showError(
        context,
        'Não foi possível identificar a matrícula ou a turma.',
      );
      return;
    }

    setState(() {
      _atualizandoMatricula = true;
    });

    try {
      await AuthService().atualizarMatriculaEnfermeira(
        matriculaId,
        'matriculado',
        turmaEscolhida.toString(),
      );

      await _carregarDados();

      if (!mounted) return;

      ToastService.showSuccess(
        context,
        'Usuário matriculado com sucesso na turma: $turmaEscolhida',
      );
    } catch (e) {
      if (!mounted) return;

      ToastService.showError(
        context,
        'Não foi possível alocar o paciente na turma.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _atualizandoMatricula = false;
        });
      }
    }
  }

  Future<void> _confirmarMatricula(String opcao) async {
    if (!_podeAlocarMatricula) return;

    final turma = opcao == 'primeira'
        ? _matricula!['turma_horario']
        : _matricula!['segunda_opcao_turma'];

    final confirmar = await showBlurDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFDF9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Confirmar matrícula',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: _primary,
            ),
          ),
          content: Text(
            'Deseja matricular ${widget.usuarioNome} na turma '
            '"${_valor(turma)}"?',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.6,
              color: _secondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _accent),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (confirmar == true && mounted) {
      await _alocarTurma(opcao);
    }
  }

  Map<String, List<String>> _obterComorbidades([
    Map<String, dynamic>? matricula,
  ]) {
    final raw = (matricula ?? _matricula)?['comorbidades'];

    const categorias = {
      'cancer': 'Câncer',
      'cardiovascular': 'Cardiovascular',
      'metabolico': 'Metabólico',
      'psiquiatrico': 'Psiquiátrico',
      'respiratorio': 'Respiratório',
    };

    Map dados = {};

    try {
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is Map) dados = decoded;
    } catch (_) {}

    final resultado = <String, List<String>>{};

    for (final entry in categorias.entries) {
      final lista = dados[entry.key];
      final valores = <String>[];

      if (lista is List) {
        for (final item in lista) {
          final valor = item is Map ? item['valor'] : item;
          final texto = valor?.toString().trim() ?? '';

          if (texto.isEmpty || texto.toLowerCase() == 'null') continue;

          final normalizado = texto.toLowerCase();

          if (normalizado == 'nenhum') {
            valores.add('Nenhum');
          } else if (normalizado == 'outro' || normalizado == 'outros') {
            final detalhe = item is Map
                ? item['outroTexto']?.toString().trim() ?? ''
                : '';

            valores.add(detalhe.isEmpty ? 'Outros' : 'Outros: $detalhe');
          } else {
            valores.add(texto[0].toUpperCase() + texto.substring(1));
          }
        }
      }

      resultado[entry.value] = valores.isEmpty ? ['Não informado'] : valores;
    }

    return resultado;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            if (!_isLoading && _erro == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: _buildNavigation(),
              ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _accent,
                        strokeWidth: 2.5,
                      ),
                    )
                  : _erro != null
                  ? _buildErro()
                  : RefreshIndicator(
                      color: _accent,
                      onRefresh: _carregarDados,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isMobile = constraints.maxWidth < 760;

                          final padding = isMobile
                              ? 16.0
                              : constraints.maxWidth < 1100
                              ? 24.0
                              : 32.0;

                          return SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              padding,
                              24,
                              padding,
                              40,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1600,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPatientHeader(isMobile),
                                    const SizedBox(height: 20),
                                    _buildOverview(isMobile),
                                    const SizedBox(height: 24),

                                    _buildSelectedSection(),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
            if (!_isLoading &&
                _erro == null &&
                _abaSelecionada == 3 &&
                _podeAlocarMatricula)
              _buildRodapeMatricula(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final mobile = MediaQuery.sizeOf(context).width < 760;

    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 20),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: _accent,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Ficha do paciente',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildTopBarAction(
            icon: Icons.refresh_rounded,
            tooltip: 'Atualizar informa\u00e7\u00f5es',
            color: _accent,
            onPressed: _isLoading || _finalizandoAcompanhamento
                ? null
                : _carregarDados,
          ),
          const SizedBox(width: 8),
          _buildTopBarAction(
            icon: Icons.close,
            tooltip: 'Fechar ficha',
            color: _secondary,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBarAction({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          hoverColor: color.withValues(alpha: 0.07),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: Icon(
              icon,
              color: onPressed == null ? color.withValues(alpha: 0.35) : color,
              size: 19,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientHeader(bool isMobile) {
    final nome = _valor(_usuario?['nome_completo'] ?? widget.usuarioNome);
    final idade = _valor(_usuario?['idade']);
    final sexo = _valor(_usuario?['sexo']);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFE1EDF6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD2E2ED)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -100,
            top: -170,
            child: IgnorePointer(
              child: Container(
                width: 440,
                height: 440,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _accent.withOpacity(0.06),
                    width: 55,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _accent.withOpacity(0.06),
                        width: 38,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobile ? 22 : 32),
            child: isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAvatar(64),
                      const SizedBox(height: 18),
                      _buildPatientIdentity(nome, idade, sexo),
                      const SizedBox(height: 18),
                      _buildStatusBadge(),
                    ],
                  )
                : Row(
                    children: [
                      _buildAvatar(88),
                      const SizedBox(width: 24),
                      Expanded(child: _buildPatientIdentity(nome, idade, sexo)),
                      const SizedBox(width: 20),
                      _buildStatusBadge(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(double size) {
    final nome = _valor(_usuario?['nome_completo'] ?? widget.usuarioNome);
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList();

    final iniciais = partes.isEmpty
        ? 'P'
        : partes.length == 1
        ? partes.first.substring(0, 1).toUpperCase()
        : '${partes.first.substring(0, 1)}${partes.last.substring(0, 1)}'
              .toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        iniciais,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size * 0.35,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildPatientIdentity(String nome, String idade, String sexo) {
    final mobile = MediaQuery.of(context).size.width < 760;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ACOMPANHAMENTO INDIVIDUAL',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: _accent,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          nome,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: mobile ? 28 : 38,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
            color: _primary,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 18,
          runSpacing: 10,
          children: [
            _buildInlineInfo(Icons.badge_outlined, 'ID ${widget.usuarioId}'),
            if (idade != 'Não informado')
              _buildInlineInfo(Icons.cake_outlined, '$idade anos'),
            if (sexo != 'Não informado')
              _buildInlineInfo(Icons.person_outline_rounded, sexo),
          ],
        ),
      ],
    );
  }

  Widget _buildInlineInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _secondary),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            color: _secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    final status = _matricula?['status'] == 'em_espera'
        ? 'em_espera'
        : _acompanhamento?['status']?.toString() ??
              _matricula?['status']?.toString();

    String label;
    Color color;

    switch (status) {
      case 'em_tratamento':
      case 'pos_tratamento':
      case 'encerrado':
      case 'interrompido':
        label = _situacaoAssistencial(status);
        color = _corAssistencial(status);
        break;
      case 'matriculado':
        label = 'Matriculado';
        color = _success;
        break;
      case 'em_espera':
        label = 'Em espera';
        color = _warning;
        break;
      case 'concluida':
        label = 'Matrícula concluída';
        color = _accent;
        break;
      case 'cancelada':
      case 'cancelado':
        label = 'Cancelado';
        color = _danger;
        break;
      default:
        label = status == null ? 'Sem matrícula' : status.replaceAll('_', ' ');
        color = _secondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        border: Border.all(color: color.withOpacity(0.22)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(bool isMobile) {
    final score = _matricula?['score_fagestrom'];
    final situacao = _acompanhamento?['status'];

    final items = [
      _OverviewItem(
        'Teste de Fagerström',
        score == null ? 'Não realizado' : '$score pontos',
        Icons.monitor_heart_outlined,
        _accent,
      ),
      _OverviewItem(
        'Registros de sintomas',
        '${_sintomas.length}',
        Icons.show_chart_rounded,
        _purple,
      ),
      _OverviewItem(
        'Situação assistencial',
        _situacaoAssistencial(situacao),
        Icons.medical_services_outlined,
        _corAssistencial(situacao),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 600 ? 1 : 3;
        const spacing = 14.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: Container(
                constraints: const BoxConstraints(minHeight: 150),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    item.color.withOpacity(0.09),
                    Colors.white,
                  ),
                  border: Border.all(color: item.color.withOpacity(0.18)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: item.color, size: 22),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      item.value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: item.label == 'Situação assistencial'
                            ? 19
                            : 26,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.6,
                        color: item.color,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.label,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: _secondary,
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

  Widget _buildNavigation() {
    const labels = [
      'Visão geral',
      'Prontuário',
      'Evolução',
      'Matrícula',
      'Acompanhamento',
    ];

    const icons = [
      Icons.dashboard_outlined,
      Icons.assignment_outlined,
      Icons.show_chart_rounded,
      Icons.school_outlined,
      Icons.medical_services_outlined,
    ];

    Widget item(int index) {
      final selected = _abaSelecionada == index;

      return Material(
        color: selected ? _accent : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => _abaSelecionada = index);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icons[index],
                  size: 19,
                  color: selected ? Colors.white : _secondary,
                ),
                const SizedBox(width: 9),
                Text(
                  labels[index],
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : _secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(17),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 1050) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: List.generate(labels.length, item)),
            );
          }

          return Row(
            children: List.generate(
              labels.length,
              (index) => Expanded(child: item(index)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedSection() {
    switch (_abaSelecionada) {
      case 1:
        return _buildSection(
          title: 'Prontuário de acompanhamento',
          subtitle: 'Histórico de atendimentos individuais',
          icon: Icons.assignment_outlined,
          child: EnfermeiraProntuarioWidget(usuarioId: widget.usuarioId),
        );
      case 2:
        return _buildEvolucao();
      case 3:
        return _buildMatricula();
      case 4:
        return _buildAcompanhamentos();
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildDadosPessoais(),
            const SizedBox(height: 20),
            _buildObjetivos(),
          ],
        );
    }
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(19, 19, 19, 17),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _accent, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: _secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null &&
                    MediaQuery.of(context).size.width >= 1000) ...[
                  const SizedBox(width: 16),
                  trailing,
                ],
              ],
            ),
          ),
          if (trailing != null && MediaQuery.sizeOf(context).width < 1000)
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 0, 19, 16),
              child: trailing,
            ),
          const Divider(height: 1, color: _border),
          Padding(padding: const EdgeInsets.all(19), child: child),
        ],
      ),
    );
  }

  bool get _podeFinalizarAcompanhamento {
    final vinculo = _acompanhamento;
    final id = _inteiro(vinculo?['id']);

    return vinculo != null &&
        id != null &&
        id > 0 &&
        vinculo['status'] == 'pos_tratamento' &&
        vinculo['data_encerramento'] == null &&
        _acompanhamentos
                .where(
                  (item) =>
                      item['data_encerramento'] == null &&
                      [
                        'em_tratamento',
                        'pos_tratamento',
                      ].contains(item['status']),
                )
                .length ==
            1;
  }

  Widget _buildBotaoFinalizarAcompanhamento() {
    return FilledButton.icon(
      onPressed: _finalizandoAcompanhamento
          ? null
          : _abrirFinalizacaoAcompanhamento,
      icon: _finalizandoAcompanhamento
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2, color: _accent),
            )
          : const Icon(Icons.event_available_outlined, size: 18),
      label: Text(
        _finalizandoAcompanhamento
            ? 'Finalizando...'
            : 'Finalizar acompanhamento',
      ),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _abrirFinalizacaoAcompanhamento() async {
    if (!_podeFinalizarAcompanhamento || _finalizandoAcompanhamento) {
      return;
    }

    final acompanhamentoId = _inteiro(_acompanhamento?['id']);

    if (acompanhamentoId == null) return;

    final nome = _valor(_usuario?['nome_completo'] ?? widget.usuarioNome);

    String? status;
    String motivo = '';

    final resultado = await showBlurDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, atualizarModal) {
            final cor = status == 'interrompido' ? _danger : _accent;

            final valido =
                status != null &&
                motivo.trim().isNotEmpty &&
                motivo.trim().length <= 2000;

            return AlertDialog(
              backgroundColor: const Color(0xFFFFFDF9),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Finalizar acompanhamento',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  color: _primary,
                ),
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _accentSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              color: _accent,
                              size: 25,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nome,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: _primary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Pós-tratamento',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: _secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Tipo de finalização',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...[
                        {
                          'status': 'encerrado',
                          'titulo': 'Encerramento',
                          'descricao':
                              'Finalização planejada do vínculo assistencial.',
                        },
                        {
                          'status': 'interrompido',
                          'titulo': 'Interrupção',
                          'descricao':
                              'Finalização não planejada do acompanhamento.',
                        },
                      ].map((opcao) {
                        final selecionado = status == opcao['status'];

                        final corOpcao = opcao['status'] == 'interrompido'
                            ? _danger
                            : _accent;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: selecionado
                                ? corOpcao.withOpacity(0.07)
                                : _surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: selecionado ? corOpcao : _border,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => atualizarModal(
                                () => status = opcao['status'],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Icon(
                                      selecionado
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      color: selecionado
                                          ? corOpcao
                                          : _secondary,
                                      size: 21,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opcao['titulo']!,
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: selecionado
                                                  ? corOpcao
                                                  : _primary,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            opcao['descricao']!,
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              height: 1.5,
                                              color: _secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      const Text(
                        'Justificativa obrigatória',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 2000,
                        onChanged: (valor) =>
                            atualizarModal(() => motivo = valor),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: _primary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Descreva o motivo da finalização...',
                          hintStyle: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: _secondary,
                          ),
                          filled: true,
                          fillColor: _surface,
                          contentPadding: const EdgeInsets.all(14),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: cor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _warning.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _warning.withOpacity(0.22)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: _warning,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Após a confirmação, novos atendimentos neste vínculo serão bloqueados. O histórico será preservado e o paciente será notificado. A finalização não confirma abstinência ou sucesso clínico.',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  height: 1.6,
                                  color: _secondary,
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
              actions: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _secondary,
                    side: const BorderSide(color: _border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: valido
                      ? () => Navigator.pop(dialogContext, <String, String>{
                          'status': status!,
                          'motivo': motivo.trim(),
                        })
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: cor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Confirmar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted ||
        resultado == null ||
        !_podeFinalizarAcompanhamento ||
        _finalizandoAcompanhamento ||
        _inteiro(_acompanhamento?['id']) != acompanhamentoId) {
      return;
    }

    setState(() => _finalizandoAcompanhamento = true);

    try {
      final resposta = await AcompanhamentoService().encerrar(
        acompanhamentoId: acompanhamentoId,
        status: resultado['status']!,
        motivo: resultado['motivo']!,
      );

      if (resposta['success'] != true) {
        throw StateError('Finalização não confirmada.');
      }

      if (!mounted) return;

      await _carregarDados();

      if (!mounted) return;

      ToastService.showSuccess(
        context,
        resultado['status'] == 'interrompido'
            ? 'Acompanhamento interrompido com sucesso.'
            : 'Acompanhamento encerrado com sucesso.',
      );
    } catch (_) {
      if (!mounted) return;

      await _carregarDados();

      if (!mounted) return;

      ToastService.showError(
        context,
        'Não foi possível confirmar a finalização. Verifique a situação atual do vínculo.',
      );
    } finally {
      if (mounted) {
        setState(() => _finalizandoAcompanhamento = false);
      }
    }
  }

  Widget _buildResumoAssistencial() {
    final acompanhamento = _acompanhamento;

    return _buildSection(
      title: 'Vínculo assistencial',
      subtitle: 'Situação do acompanhamento nesta unidade',
      icon: Icons.medical_services_outlined,
      trailing: _podeFinalizarAcompanhamento
          ? _buildBotaoFinalizarAcompanhamento()
          : null,
      child: acompanhamento == null
          ? _buildEmpty(
              Icons.medical_services_outlined,
              'Sem vínculo assistencial registrado',
              'Ainda não existe um acompanhamento associado a este paciente.',
            )
          : _buildVinculoAssistencial(acompanhamento),
    );
  }

  Widget _buildVinculoAssistencial(Map<String, dynamic> item) {
    final status = item['status'];
    final cor = _corAssistencial(status);
    final encerrado = ['encerrado', 'interrompido'].contains(status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cor.withOpacity(0.07),
            border: Border.all(color: cor.withOpacity(0.18)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.medical_services_outlined, color: cor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _situacaoAssistencial(status),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: cor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildDetail(
          'Data de referência do vínculo',
          _formatarData(item['data_inicio']),
          Icons.calendar_today_outlined,
        ),
        _buildDetail(
          'Origem da data de referência',
          _origemInicio(item['origem_data_inicio']),
          Icons.info_outline_rounded,
        ),
        if (item['matricula_id'] != null)
          _buildDetail(
            'Matrícula de origem',
            'Nº ${item['matricula_id']}',
            Icons.assignment_ind_outlined,
          ),
        if (item['data_inicio_pos_tratamento'] != null)
          _buildDetail(
            'Início do pós-tratamento',
            _formatarData(item['data_inicio_pos_tratamento']),
            Icons.favorite_border_rounded,
          ),
        if (encerrado) ...[
          _buildDetail(
            'Data de encerramento',
            _formatarData(item['data_encerramento']),
            Icons.event_available_outlined,
          ),
          _buildDetail(
            'Justificativa',
            _valor(item['motivo_encerramento']),
            Icons.description_outlined,
          ),
          if (item['enfermeiro_encerramento_nome'] != null)
            _buildDetail(
              'Profissional respons\u00e1vel',
              _valor(item['enfermeiro_encerramento_nome']),
              Icons.person_outline_rounded,
            ),
        ],
        const SizedBox(height: 4),
        const Text(
          'As datas do vínculo são referências assistenciais e administrativas. Não confirmam abstinência ou sucesso clínico.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            height: 1.6,
            color: _secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildAcompanhamentos() {
    const situacoes = {
      'matriculado': 'Matriculado',
      'em_espera': 'Em espera',
      'concluida': 'Concluída',
      'cancelada': 'Cancelada',
      'cancelado': 'Cancelada',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSection(
          title: 'Histórico assistencial',
          subtitle: 'Vínculos registrados nesta unidade',
          icon: Icons.history_rounded,
          trailing: _podeFinalizarAcompanhamento
              ? _buildBotaoFinalizarAcompanhamento()
              : null,
          child: _acompanhamentos.isEmpty
              ? _buildEmpty(
                  Icons.history_rounded,
                  'Nenhum acompanhamento registrado',
                  'Não existem vínculos assistenciais disponíveis.',
                )
              : Column(
                  children: _acompanhamentos.map((item) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _surface,
                        border: Border.all(color: _border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _buildVinculoAssistencial(item),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 20),
        _buildSection(
          title: 'Histórico de matrículas',
          subtitle: 'Participações registradas no programa',
          icon: Icons.school_outlined,
          child: _matriculas.isEmpty
              ? _buildEmpty(
                  Icons.school_outlined,
                  'Nenhuma matrícula registrada',
                  'Não há matrículas disponíveis nesta unidade.',
                )
              : Column(
                  children: _matriculas.map((item) {
                    final status = item['status']?.toString() ?? '';

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _surface,
                        border: Border.all(color: _border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDetail(
                            'Matrícula nº ${_valor(item['id'])}',
                            situacoes[status] ?? _valor(status),
                            Icons.assignment_ind_outlined,
                          ),
                          _buildDetail(
                            'Turma',
                            _valor(item['turma_horario']),
                            Icons.groups_outlined,
                          ),
                          _buildDetail(
                            'Data da inscrição',
                            _formatarData(item['created_at']),
                            Icons.calendar_today_outlined,
                          ),
                          if (item['data_encerramento'] != null)
                            _buildDetail(
                              'Encerramento da matrícula',
                              _formatarData(item['data_encerramento']),
                              Icons.event_available_outlined,
                            ),
                          if (status == 'cancelada') ...[
                            _buildDetail(
                              'Respons\u00e1vel pelo cancelamento',
                              _responsavelCancelamento(item),
                              Icons.person_outline_rounded,
                            ),
                            _buildDetail(
                              'Justificativa do cancelamento',
                              _valor(item['motivo_cancelamento']),
                              Icons.description_outlined,
                            ),
                          ],
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: const EdgeInsets.only(top: 8),
                            title: const Text(
                              'Dados da inscrição',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _accent,
                              ),
                            ),
                            children: [
                              _buildDetail(
                                'Escolaridade',
                                _valor(item['escolaridade']),
                                Icons.school_outlined,
                              ),
                              _buildDetail(
                                'Score Fagerström',
                                _valor(item['score_fagestrom']),
                                Icons.monitor_heart_outlined,
                              ),
                              _buildDetail(
                                'Medicamento',
                                _valor(item['medicamento']),
                                Icons.medication_outlined,
                              ),
                              if (item['status'] == 'em_espera' &&
                                  item['data_encerramento'] == null &&
                                  item['segunda_opcao_turma'] != null)
                                _buildDetail(
                                  'Segunda opção de turma',
                                  _valor(item['segunda_opcao_turma']),
                                  Icons.swap_horiz_rounded,
                                ),
                              _buildComorbidades(item),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        if (_turmasConcluidas.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildSection(
            title: 'Histórico de turmas',
            subtitle: 'Participações em turmas finalizadas',
            icon: Icons.groups_outlined,
            child: Column(
              children: _turmasConcluidas.map((item) {
                return _buildDetail(
                  _valor(item['turma_horario']),
                  'Finalização: ${_formatarData(item['data_fim'])}',
                  Icons.history_rounded,
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDadosPessoais() {
    return _buildSection(
      title: 'Dados pessoais',
      subtitle: 'Informações cadastrais do paciente',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          _buildDetail(
            'Nome completo',
            _valor(_usuario?['nome_completo']),
            Icons.badge_outlined,
          ),
          _buildDetail(
            'E-mail',
            _valor(_usuario?['email']),
            Icons.mail_outline_rounded,
          ),
          _buildDetail(
            'Telefone',
            _formatarTelefone(_usuario?['telefone']),
            Icons.phone_outlined,
          ),
          _buildDetail(
            'CPF',
            _formatarCpf(_usuario?['cpf']),
            Icons.assignment_ind_outlined,
          ),
          _buildDetail('Sexo', _valor(_usuario?['sexo']), Icons.person_outline),
          _buildDetail(
            'Data de nascimento',
            _formatarData(_usuario?['data_nascimento']),
            Icons.calendar_today_outlined,
          ),
          _buildDetail(
            'Idade',
            _usuario?['idade'] == null
                ? 'Não informado'
                : '${_usuario!['idade']} anos',
            Icons.cake_outlined,
            last: true,
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(
    String label,
    String value,
    IconData icon, {
    bool last = false,
  }) {
    final vazio = value == 'Não informado' || value.trim().isEmpty;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: last ? 0 : 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _accent, size: 18),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: _secondary,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  vazio ? 'Não informado' : value,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: vazio ? _secondary : _primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _mostrarFrequenciaPaciente() async {
    final matriculaId = _inteiro(_matricula?['id']);

    if (matriculaId == null || matriculaId <= 0) return;

    try {
      final response = await AuthService().getFrequenciaPaciente(matriculaId);

      if (!mounted) return;

      await FrequenciaModal.show(
        context,
        titulo: 'Frequência do paciente',
        subtitulo: widget.usuarioNome,
        presencas: response['presencas'] as List? ?? [],
        estatisticas: Map<String, dynamic>.from(
          response['estatisticas'] as Map? ??
              {'percentual': '0', 'presentes': 0, 'faltas': 0, 'total': 0},
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ToastService.showError(
        context,
        'Não foi possível carregar a frequência do paciente.',
      );
    }
  }

  Widget _buildAcoesMatricula() {
    Widget botao({
      required String titulo,
      required IconData icone,
      required Color cor,
      required VoidCallback acao,
    }) {
      return FilledButton.icon(
        onPressed: acao,
        icon: Icon(icone, size: 17, color: Colors.white),
        label: Text(titulo),
        style: FilledButton.styleFrom(
          backgroundColor: cor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        botao(
          titulo: 'Ver frequência',
          icone: Icons.calendar_month_outlined,
          cor: _success,
          acao: _mostrarFrequenciaPaciente,
        ),
      ],
    );
  }

  String _statusMatricula(dynamic status) {
    switch (status) {
      case 'matriculado':
        return 'Matriculado';
      case 'em_espera':
        return 'Em espera';
      case 'concluida':
        return 'Concluída';
      case 'cancelada':
      case 'cancelado':
        return 'Cancelada';
      default:
        return _valor(status);
    }
  }

  String _responsavelCancelamento(Map<String, dynamic> dados) {
    final nome = dados['cancelado_por_nome']?.toString().trim() ?? '';
    final tipo = dados['cancelado_por_tipo']?.toString() ?? '';

    final tipos = {
      'paciente': 'Paciente',
      'enfermeiro': 'Enfermeiro(a)',
      'admin': 'Administrador(a)',
    };

    final descricao = tipos[tipo] ?? '';

    if (nome.isNotEmpty) {
      return descricao.isEmpty ? nome : '$nome ($descricao)';
    }

    if (descricao.isNotEmpty) {
      return '$descricao - nome n\u00e3o identificado';
    }

    return 'N\u00e3o identificado';
  }

  Widget _buildMatricula() {
    if (_matricula == null) {
      return _buildSection(
        title: 'Matrícula',
        subtitle: 'Vínculo com o programa',
        icon: Icons.school_outlined,
        child: _buildEmpty(
          Icons.school_outlined,
          'Sem matrícula registrada',
          'Não há informações de matrícula para este paciente.',
        ),
      );
    }

    final emEspera = _podeAlocarMatricula;
    final segundaOpcao = _matricula!['segunda_opcao_turma'];

    return _buildSection(
      title: 'Matrícula',
      subtitle: 'Informações de participação no programa',
      icon: Icons.school_outlined,
      trailing: _buildAcoesMatricula(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetail(
            'Número da matrícula',
            _valor(_matricula!['id']),
            Icons.assignment_ind_outlined,
          ),
          _buildDetail(
            'Situação da matrícula',
            _statusMatricula(_matricula!['status']),
            Icons.info_outline_rounded,
          ),
          _buildDetail(
            'Data da inscrição',
            _formatarData(_matricula!['created_at']),
            Icons.calendar_today_outlined,
          ),
          if (_matricula!['data_encerramento'] != null)
            _buildDetail(
              'Data de encerramento',
              _formatarData(_matricula!['data_encerramento']),
              Icons.event_available_outlined,
            ),
          if (_matricula!['status'] == 'cancelada') ...[
            _buildDetail(
              'Respons\u00e1vel pelo cancelamento',
              _responsavelCancelamento(_matricula!),
              Icons.person_outline_rounded,
            ),
            _buildDetail(
              'Justificativa do cancelamento',
              _valor(_matricula!['motivo_cancelamento']),
              Icons.description_outlined,
            ),
          ],
          _buildDetail(
            'Escolaridade',
            _valor(_matricula!['escolaridade']),
            Icons.school_outlined,
          ),

          _buildDetail(
            'Unidade de atendimento',
            _valor(_matricula!['upa_nome']),
            Icons.local_hospital_outlined,
          ),
          _buildDetail(
            'Score Fagerström',
            _valor(_matricula!['score_fagestrom']),
            Icons.monitor_heart_outlined,
          ),
          _buildDetail(
            'Medicamento',
            _valor(_matricula!['medicamento']),
            Icons.medication_outlined,
          ),
          _buildDetail(
            'Turma',
            _valor(_matricula!['turma_horario']),
            Icons.groups_outlined,
          ),
          if (emEspera && segundaOpcao != null)
            _buildDetail(
              'Segunda opção',
              _valor(segundaOpcao),
              Icons.swap_horiz_rounded,
              last: false,
            ),
          const SizedBox(height: 18),
          const Divider(color: _border),
          const SizedBox(height: 16),
          const Text(
            'Comorbidades',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _primary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Condições de saúde informadas na inscrição.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 14),
          _buildComorbidades(),
        ],
      ),
    );
  }

  Widget _buildMatriculaActions() {
    final temSegunda =
        (_matricula?['segunda_opcao_turma']?.toString().trim() ?? '')
            .isNotEmpty;

    const estiloTexto = TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: FontWeight.w600,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final primeira = SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: _atualizandoMatricula
                ? null
                : () => _confirmarMatricula('primeira'),
            icon: _atualizandoMatricula
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 19),
            label: const Text('Matricular 1\u00aa op\u00e7\u00e3o'),
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              elevation: 0,
              textStyle: estiloTexto,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        );

        final segunda = SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _atualizandoMatricula
                ? null
                : () => _confirmarMatricula('segunda'),
            icon: const Icon(Icons.event_available_outlined, size: 19),
            label: const Text('Matricular 2\u00aa op\u00e7\u00e3o'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _accent,
              backgroundColor: _accentSoft,
              side: const BorderSide(color: _accent),
              textStyle: estiloTexto,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        );

        if (!temSegunda) {
          return SizedBox(width: double.infinity, child: primeira);
        }

        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [primeira, const SizedBox(height: 9), segunda],
          );
        }

        return Row(
          children: [
            Expanded(child: primeira),
            const SizedBox(width: 12),
            Expanded(child: segunda),
          ],
        );
      },
    );
  }

  Widget _buildRodapeMatricula() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aloca\u00e7\u00e3o de turma',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Selecione uma das op\u00e7\u00f5es escolhidas pelo paciente.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 12),
          _buildMatriculaActions(),
        ],
      ),
    );
  }

  Widget _buildObjetivos() {
    final stopDate = DateTime.tryParse(
      _usuario?['stop_date']?.toString() ?? '',
    );

    return _buildSection(
      title: 'Objetivos e acompanhamento',
      subtitle: 'Metas registradas pelo paciente',
      icon: Icons.flag_outlined,
      child: stopDate == null
          ? _buildEmpty(
              Icons.flag_outlined,
              'Nenhuma meta definida',
              'O paciente ainda não registrou uma data para parar de fumar.',
              color: _success,
            )
          : _buildObjetivosContent(stopDate),
    );
  }

  Widget _buildObjetivosContent(DateTime stopDate) {
    final hoje = DateTime.now();

    final inicio = DateTime(stopDate.year, stopDate.month, stopDate.day);

    final atual = DateTime(hoje.year, hoje.month, hoje.day);

    final dias = atual.difference(inicio).inDays;
    final meta = _inteiro(_usuario?['target_days']);
    final progresso = meta != null && meta > 0 && dias >= 0
        ? (dias / meta).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _accentSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _accent.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    color: _accent,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Tempo desde a data de parada',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                dias < 0
                    ? 'Início em ${-dias} dias'
                    : '$dias ${dias == 1 ? 'dia' : 'dias'}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Data registrada: ${_formatarData(stopDate)}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: _secondary,
                ),
              ),
              if (meta != null && meta > 0) ...[
                const SizedBox(height: 17),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: progresso,
                    minHeight: 7,
                    backgroundColor: Colors.white,
                    valueColor: const AlwaysStoppedAnimation<Color>(_accent),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Progresso em relação à meta de $meta dias',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: _secondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 560 ? 1 : 3;
            final gap = 10.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _buildGoalMetric(
                  width,
                  'Meta',
                  meta == null ? 'Não informada' : '$meta dias',
                  Icons.flag_outlined,
                ),
                _buildGoalMetric(
                  width,
                  'Cigarros por dia',
                  _valor(_usuario?['cigarros_por_dia']),
                  Icons.smoke_free_outlined,
                ),
                _buildGoalMetric(
                  width,
                  'Valor da carteira',
                  _usuario?['valor_carteira'] == null
                      ? 'Não informado'
                      : 'R\$ ${_valor(_usuario?['valor_carteira'])}',
                  Icons.payments_outlined,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 11),
        const Text(
          'O período exibido é calculado a partir da data informada pelo paciente e não confirma, por si só, a abstinência.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            height: 1.6,
            color: _secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildGoalMetric(
    double width,
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceSoft,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 20),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: _secondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(
    IconData icon,
    String title,
    String description, {
    Color color = _accent,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withOpacity(0.025), Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withOpacity(0.07),
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 26),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: _primary,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                height: 1.6,
                color: _secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogMatriculaActions(BuildContext dialogContext) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final segunda = _matricula?['segunda_opcao_turma'] != null;

        final primeira = FilledButton(
          onPressed: _atualizandoMatricula
              ? null
              : () {
                  Navigator.pop(dialogContext);
                  _confirmarMatricula('primeira');
                },
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: const Text('Alocar 1ª opção'),
        );

        if (!segunda) return primeira;

        final segundaAcao = OutlinedButton(
          onPressed: _atualizandoMatricula
              ? null
              : () {
                  Navigator.pop(dialogContext);
                  _confirmarMatricula('segunda');
                },
          child: const Text('2ª opção'),
        );

        if (constraints.maxWidth < 380) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [primeira, const SizedBox(height: 8), segundaAcao],
          );
        }

        return Row(
          children: [
            Expanded(flex: 3, child: primeira),
            const SizedBox(width: 9),
            Expanded(flex: 2, child: segundaAcao),
          ],
        );
      },
    );
  }

  Widget _buildDialogDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: _secondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComorbidades([Map<String, dynamic>? matricula]) {
    final dados = _obterComorbidades(matricula);

    if (dados.isEmpty) {
      return _buildEmpty(
        Icons.medical_services_outlined,
        'Nenhuma comorbidade registrada',
        'Não há comorbidades registradas nesta matrícula.',
        color: _success,
      );
    }

    return Column(
      children: dados.entries.map((entry) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _surfaceSoft,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.key,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _accent,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                entry.value.join(', '),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.5,
                  color: _primary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEvolucao() {
    final registros = _sintomas.reversed.toList();

    final series = [
      _SymptomSeries('Ansiedade', 'ansiedade', _accent),
      _SymptomSeries('Irritabilidade', 'irritabilidade', _danger),
      _SymptomSeries('Insônia', 'insonia', _purple),
      _SymptomSeries('Fome', 'fome', const Color(0xFFE39A55)),
      _SymptomSeries('Concentração', 'dificuldade_concentracao', _success),
      _SymptomSeries('Vontade de fumar', 'vontade_fumar', _warning),
    ];

    final ativos = registros.isEmpty
        ? <_SymptomSeries>[]
        : series.where((item) => _seriesVisiveis[item.label] == true).toList();

    final labels = registros.map((registro) {
      final data = DateTime.tryParse(registro['data']?.toString() ?? '');

      if (data == null) {
        return _valor(registro['data']);
      }

      return '${data.day.toString().padLeft(2, '0')}/'
          '${data.month.toString().padLeft(2, '0')}';
    }).toList();

    return _buildSection(
      title: 'Evolução dos sintomas',
      subtitle:
          '${registros.length} ${registros.length == 1 ? 'registro' : 'registros'} de acompanhamento',
      icon: Icons.show_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Intensidade dos sintomas',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: _primary,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Selecione os indicadores para mostrar ou ocultar suas linhas.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: series.map((item) {
              final selected = _seriesVisiveis[item.label] ?? false;

              return FilterChip(
                selected: selected,
                showCheckmark: false,
                backgroundColor: _surface,
                selectedColor: item.color.withOpacity(0.1),
                side: BorderSide(
                  color: selected ? item.color.withOpacity(0.4) : _border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: selected
                            ? item.color
                            : _secondary.withOpacity(0.35),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? _primary : _secondary,
                      ),
                    ),
                  ],
                ),
                onSelected: (value) {
                  setState(() {
                    _seriesVisiveis[item.label] = value;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          if (registros.isEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: _accent, size: 19),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'O paciente ainda n\u00e3o possui registros de sintomas no per\u00edodo consultado.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.5,
                        color: _accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
            decoration: BoxDecoration(
              color: _surfaceSoft,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SizedBox(
              height: 310,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = [
                    constraints.maxWidth,
                    registros.length * 65.0 + 60,
                    320.0,
                  ].reduce((a, b) => a > b ? a : b);

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth,
                      child: LineChart(
                        LineChartData(
                          minX: 0,
                          maxX: registros.length > 1
                              ? (registros.length - 1).toDouble()
                              : 1,
                          minY: 0,
                          maxY: 10,
                          clipData: const FlClipData.all(),
                          gridData: FlGridData(
                            show: true,
                            horizontalInterval: 2,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (value) {
                              return const FlLine(
                                color: _border,
                                strokeWidth: 1,
                              );
                            },
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: const Border(
                              bottom: BorderSide(color: _border),
                              left: BorderSide(color: _border),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                interval: 2,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    value.toInt().toString(),
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10,
                                      color: _secondary,
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 30,
                                interval: 1,
                                getTitlesWidget: (value, meta) {
                                  final index = value.toInt();

                                  if (index < 0 ||
                                      index >= labels.length ||
                                      value != index.toDouble()) {
                                    return const SizedBox.shrink();
                                  }

                                  return Padding(
                                    padding: const EdgeInsets.only(top: 9),
                                    child: Text(
                                      labels[index],
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 10,
                                        color: _secondary,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            enabled: registros.isNotEmpty,
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (spots) {
                                return spots.map((spot) {
                                  final serie = ativos[spot.barIndex];

                                  return LineTooltipItem(
                                    '${serie.label}: '
                                    '${spot.y.toStringAsFixed(0)}',
                                    TextStyle(
                                      color: serie.color,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  );
                                }).toList();
                              },
                            ),
                          ),
                          lineBarsData: ativos.map((serie) {
                            return LineChartBarData(
                              spots: List.generate(
                                registros.length,
                                (index) => FlSpot(
                                  index.toDouble(),
                                  _numero(registros[index][serie.key]),
                                ),
                              ),
                              isCurved: registros.length > 2,
                              curveSmoothness: 0.2,
                              preventCurveOverShooting: true,
                              color: serie.color,
                              barWidth: 2.5,
                              isStrokeCapRound: true,
                              dotData: FlDotData(show: registros.length <= 8),
                              belowBarData: BarAreaData(show: false),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Escala de intensidade de 0 a 10. Os dados representam os registros informados pelo paciente.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              height: 1.6,
              color: _secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: _danger, size: 42),
            const SizedBox(height: 14),
            Text(
              _erro ?? 'Erro ao carregar informações.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: _primary,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _carregarDados,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _OverviewItem(this.label, this.value, this.icon, this.color);
}

class _SymptomSeries {
  final String label;
  final String key;
  final Color color;

  const _SymptomSeries(this.label, this.key, this.color);
}

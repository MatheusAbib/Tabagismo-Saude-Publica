import 'dart:async';
import 'package:tabagismo_app/services/enrollment_service.dart';
import 'package:tabagismo_app/services/sintoma_service.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:tabagismo_app/widgets/shared/solicitacoes_pos_tratamento_widget.dart';
import 'package:provider/provider.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/polling_service.dart';
import 'package:tabagismo_app/widgets/loading_overlay.dart';
import 'package:tabagismo_app/widgets/footer_widget.dart';
import 'package:tabagismo_app/widgets/header/header_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/fagerstrom_modal_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/sintomas_modal_widget.dart';
import 'package:tabagismo_app/widgets/user/home_materiais_widget.dart';
import 'package:tabagismo_app/widgets/user/home_metas_widget.dart';
import 'package:tabagismo_app/widgets/user/home_sobre_widget.dart';
import 'package:tabagismo_app/screens/sobre_screen.dart';
import 'package:tabagismo_app/screens/upa_screen.dart';
import 'package:tabagismo_app/screens/matriculas_screen.dart';
import 'package:tabagismo_app/screens/pos_tratamento_screen.dart';
import 'package:tabagismo_app/widgets/header/modals/meu_acompanhamento_modal.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const HomeScreen({Key? key, required this.userData}) : super(key: key);
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _bgBase = Color(0xFFFAF8F3);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF333333);
  static const Color _textSecondary = Color(0xFF4E4E4E);
  static const Color _menta50 = Color(0xFFD9F0E6);
  static const Color _menta300 = Color(0xFF8CD4B9);
  static const Color _menta900 = Color(0xFF2F7A63);
  static const Color _terra50 = Color(0xFFF2D9CC);
  static const Color _terra700 = Color(0xFF8F4A2C);
  static const Color _heroBackground = Color(0xFFE8EFF2);
  static const Color _heroBlue = Color(0xFF426E8C);
  static const Color _goalsBackground = Color(0xFFFFFFFF);
  static const Color _materialsBackground = Color(0xFFF8F6F0);
  static const Color _aboutBackground = Color(0xFFFCFBF8);
  final EnrollmentService _heroEnrollmentService = EnrollmentService();
  final SintomaService _heroSintomaService = SintomaService();
  List<Map<String, dynamic>> _heroSymptoms = [];
  Map<String, dynamic>? _heroEnrollment;
  Map<String, dynamic>? _heroNextLesson;
  bool _heroHasCompleted = false;
  bool _heroCanEnroll = false;
  Map<String, dynamic>? _heroFollowUp;
  String _heroCareStatus = 'carregando';
  bool _heroEnrollmentLoaded = false;
  bool _heroSymptomsLoaded = false;
  bool _heroScheduleError = false;
  bool _heroFetching = false;
  late Map<String, dynamic> _userData;
  bool _isLoggedIn = false;
  bool _isLoading = true;
  int _ultimaVersao = 0;
  Timer? _updateTimer;
  final GlobalKey _metasKey = GlobalKey();
  final GlobalKey _materiaisKey = GlobalKey();
  final GlobalKey _sobreKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    _userData = Map<String, dynamic>.from(widget.userData);
    final userId = _userData['id'];
    final token = _userData['token'];
    _isLoggedIn =
        (userId is num && userId > 0) ||
        (token != null && token.toString().isNotEmpty);
    _carregarDados();
    if (_isLoggedIn) {
      _loadGoalData();
      _loadFagerstromScore();
      _loadHeroData();
    }
    _startRealtimeUpdate();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    if (!_isLoading && mounted) {
      setState(() => _isLoading = true);
    }
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _recarregarSilenciosamente() async {
    if (!_isLoggedIn) return;
    await Future.wait([
      _loadGoalData(),
      _loadFagerstromScore(),
      _loadHeroData(),
    ]);
  }

  void _startRealtimeUpdate() {
    _updateTimer = Timer.periodic(const Duration(hours: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _loadGoalData() async {
    try {
      final authService = AuthService();
      final response = await authService.getUserData();
      final userData = response['user'];
      if (!mounted || userData == null) return;
      setState(() {
        if (userData['stop_date'] != null &&
            userData['stop_date'].toString().isNotEmpty &&
            userData['stop_date'].toString() != 'null') {
          _userData['stopDate'] = userData['stop_date'].toString();
        }
        final targetDays = int.tryParse(
          userData['target_days']?.toString() ?? '',
        );
        if (targetDays != null && targetDays > 0) {
          _userData['targetDays'] = targetDays;
        }
        final cigarrosPorDia = int.tryParse(
          userData['cigarros_por_dia']?.toString() ?? '',
        );
        if (cigarrosPorDia != null && cigarrosPorDia > 0) {
          _userData['cigarrosPorDia'] = cigarrosPorDia;
        }
        final valorCarteira = double.tryParse(
          userData['valor_carteira']?.toString() ?? '',
        );
        if (valorCarteira != null && valorCarteira > 0) {
          _userData['valorCarteira'] = valorCarteira;
        }
      });
    } catch (e) {
      debugPrint('Erro ao carregar meta: $e');
    }
  }

  Future<void> _loadFagerstromScore() async {
    try {
      final response = await AuthService().getUserData();
      final userData = response['user'];

      if (!mounted || userData == null) return;

      final score = int.tryParse(userData['scoreFagestrom']?.toString() ?? '');

      setState(() {
        _userData['scoreFagestrom'] = score != null && score >= 0 && score <= 10
            ? score
            : null;

        _userData['dataFagerstrom'] = userData['dataFagerstrom'];
      });
    } catch (e) {
      debugPrint('Erro ao carregar score: $e');
    }
  }

  String _heroFagerstromDescription(int? score) {
    if (score == null) {
      return 'Nenhum teste realizado.';
    }

    final date = _heroParseDate(_userData['dataFagerstrom']);

    if (date == null) {
      return 'Data do último teste indisponível.';
    }

    return 'Último teste: ${_heroFormatDate(date)}';
  }

  void _updateUserName(String newName) {
    if (!mounted) return;
    setState(() {
      _userData['nomeCompleto'] = newName;
    });
  }

  String _getFullName() {
    final nome =
        (_userData['nomeCompleto'] ??
                _userData['nome'] ??
                _userData['name'] ??
                '')
            .toString()
            .trim();
    if (nome.isEmpty) return '';
    return nome;
  }

  void _openUPAScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            UPAScreen(userData: _userData, onNameUpdated: _updateUserName),
      ),
    );
  }

  void _openMyEnrollments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MyEnrollmentsScreen(
          userData: _userData,
          onNameUpdated: _updateUserName,
        ),
      ),
    );
  }

  void _openSintomas() {
    SintomasModalWidget.show(context);
  }

  void _openFagerstrom() {
    FagerstromTestModal.show(
      context,
      onScoreUpdated: (score) {
        if (!mounted) return;
        setState(() {
          _userData['scoreFagestrom'] = score;
          _userData['dataFagerstrom'] = DateTime.now().toIso8601String();
        });
        _loadFagerstromScore();
      },
    );
  }

  void _openLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const SobreScreen()),
    );
  }

  void _scrollTo(GlobalKey key) {
    final sectionContext = key.currentContext;
    if (sectionContext == null) return;
    Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
      alignment: 0.02,
    );
  }

  double _horizontalPadding(double width) {
    if (width < 768) return 20;
    if (width < 1200) return 36;
    return 56;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PollingService>(
      builder: (context, pollingService, child) {
        if (_ultimaVersao != pollingService.versao) {
          _ultimaVersao = pollingService.versao;
          if (!_isLoading && _isLoggedIn) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _recarregarSilenciosamente();
              }
            });
          }
        }
        return LoadingOverlay(
          isLoading: _isLoading,
          child: Scaffold(
            backgroundColor: _bgBase,
            resizeToAvoidBottomInset: false,
            body: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  children: [
                    _isLoggedIn
                        ? HeaderWidget(
                            title: 'DESFUMO',
                            subtitle: 'Apoio ao Tabagismo',
                            icon: Icons.smoke_free_outlined,
                            userData: _userData,
                            isHome: true,
                            onNameUpdated: _updateUserName,
                          )
                        : _buildGuestHeader(constraints),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildIntroduction(constraints),
                            if (_isLoggedIn) _buildGoalsSection(constraints),
                            _buildMaterialsSection(constraints),
                            _buildAboutSection(constraints),
                            const FooterWidget(),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildIntroduction(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final isMobile = width < 768;
    final heroPadding = isMobile ? 16.0 : (width < 1200 ? 32.0 : 50.0);
    final firstName = _getFullName();

    return Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        color: _heroBackground,
        border: Border(bottom: BorderSide(color: Color(0xFFCADDEB))),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _HomeGeometricPainter(isMobile: isMobile),
                  isComplex: true,
                  willChange: false,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.18,
                child: Image.asset(
                  'assets/textures/grain.png',
                  repeat: ImageRepeat.repeat,
                  alignment: Alignment.topLeft,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              heroPadding,
              isMobile ? 26 : 38,
              heroPadding,
              isMobile ? 28 : 42,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isLoggedIn
                          ? firstName.isEmpty
                                ? 'Minha jornada'
                                : 'Olá, $firstName.'
                          : 'Acompanhamento ao tabagismo',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: isMobile ? 27 : 36,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        letterSpacing: -0.8,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isLoggedIn
                          ? _heroCareDescription
                          : 'Acesse as ferramentas do programa Desfumo.',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        height: 1.6,
                        color: _textSecondary,
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 26),
                    if (_isLoggedIn)
                      LayoutBuilder(
                        builder: (context, inner) {
                          final availableWidth = inner.maxWidth;

                          if (availableWidth < 950) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeroGoal(),
                                const SizedBox(height: 12),
                                _buildHeroTools(availableWidth),
                                const SizedBox(height: 12),
                                _buildHeroEnrollments(availableWidth),
                                const SizedBox(height: 12),
                                _buildHeroMaterials(),
                              ],
                            );
                          }

                          final rightWidth = (availableWidth - 12) * 6 / 11;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(flex: 5, child: _buildHeroGoal()),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 6,
                                      child: _buildHeroTools(rightWidth),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: _buildHeroEnrollments(
                                        (availableWidth - 12) / 2,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: _buildHeroMaterials()),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      )
                    else
                      _buildHeroModule(
                        icon: Icons.person_outline,
                        category: 'ACESSO À PLATAFORMA',
                        title: 'Entre na sua conta',
                        description:
                            'Consulte suas metas, avaliações e matrículas.',
                        action: 'Entrar ou cadastrar',
                        background: _surface,
                        accent: _heroBlue,
                        onTap: _openLogin,
                      ),
                    if (!_isLoggedIn) ...[
                      const SizedBox(height: 12),
                      _buildHeroMaterials(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroGoal() {
    final stopDate = DateTime.tryParse(
      (_userData['stopDate'] ?? _userData['stop_date'] ?? '').toString(),
    );

    final target = int.tryParse(
      (_userData['targetDays'] ?? _userData['target_days'] ?? '').toString(),
    );

    final cigarettes = int.tryParse(
      (_userData['cigarrosPorDia'] ?? _userData['cigarros_por_dia'] ?? '')
          .toString(),
    );

    final price = double.tryParse(
      (_userData['valorCarteira'] ?? _userData['valor_carteira'] ?? '')
          .toString(),
    );

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);

    final hasGoal = stopDate != null && target != null && target > 0;

    final days = stopDate == null
        ? 0
        : math.max(
            0,
            today
                .difference(
                  DateTime.utc(stopDate.year, stopDate.month, stopDate.day),
                )
                .inDays,
          );

    final progress = hasGoal ? (days / target).clamp(0.0, 1.0).toDouble() : 0.0;

    final remaining = hasGoal ? math.max(0, target - days) : 0;
    final avoided = cigarettes == null ? null : days * cigarettes;
    final savings = avoided != null && price != null
        ? avoided / 20 * price
        : null;

    return Material(
      color: const Color(0xFF3D6782),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF365C78)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _scrollTo(_metasKey),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: Colors.white.withValues(alpha: 0.04),
        splashColor: Colors.white.withValues(alpha: 0.09),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: SizedBox(
          width: double.infinity,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _HeroGoalPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _heroIcon(
                          Icons.flag_outlined,
                          Colors.white,
                          const Color(0xFF60839B),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'MINHA META',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Acessar minhas metas',
                          onPressed: () => _scrollTo(_metasKey),
                          icon: const Icon(
                            Icons.north_east_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (hasGoal) ...[
                      Text(
                        '$days ${days == 1 ? 'dia' : 'dias'}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          height: 1.05,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Desde a data de parada registrada',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Color(0xFFD9EAF5),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 1100),
                        curve: Curves.easeInOutCubic,
                        builder: (context, value, child) {
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.075),
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 16,
                              runSpacing: 14,
                              children: [
                                SizedBox(
                                  width: 96,
                                  height: 96,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned.fill(
                                        child: CircularProgressIndicator(
                                          value: value,
                                          strokeWidth: 7,
                                          strokeCap: StrokeCap.round,
                                          backgroundColor: const Color(
                                            0xFF63869D,
                                          ),
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                Color
                                              >(Color(0xFFB8E4D2)),
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${(value * 100).round()}%',
                                            style: const TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 20,
                                              fontWeight: FontWeight.w600,
                                              height: 1.1,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          const Text(
                                            'da meta',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 11,
                                              color: Color(0xFFD9EAF5),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'PRAZO DA META',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 10,
                                        letterSpacing: 0.7,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFD9EAF5),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      remaining == 0
                                          ? 'Concluído'
                                          : '$remaining ${remaining == 1 ? 'dia' : 'dias'}',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      remaining == 0
                                          ? 'Prazo alcançado'
                                          : 'Restantes para a meta',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: Color(0xFFD9EAF5),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: Color(0xFF7393A8)),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _heroMetric(
                              Icons.account_balance_wallet_outlined,
                              savings == null
                                  ? 'Não informado'
                                  : _heroMoney(savings),
                              'Economia estimada',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _heroMetric(
                              Icons.smoke_free_outlined,
                              avoided?.toString() ?? 'Não informado',
                              'Cigarros evitados (estimativa)',
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 108,
                              height: 108,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 108,
                                    height: 108,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.035,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.17,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.20,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.flag_outlined,
                                      size: 27,
                                      color: Color(0xFFD9EAF5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Nenhuma meta definida',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 310),
                              child: Text(
                                'Configure sua primeira meta para acompanhar os dias sem fumar, a economia estimada e seu progresso.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  height: 1.7,
                                  color: Color(0xFFD9EAF5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _scrollTo(_metasKey),
                        icon: Icon(
                          hasGoal
                              ? Icons.arrow_forward_rounded
                              : Icons.add_rounded,
                          size: 16,
                        ),
                        label: Text(
                          hasGoal
                              ? 'Acompanhar minha meta'
                              : 'Configurar minha meta',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _heroBlue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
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

  String _heroMoney(double value) {
    final parts = value.toStringAsFixed(2).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'R\$ $whole,${parts[1]}';
  }

  Widget _heroMetric(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFB8E4D2), size: 17),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            height: 1.4,
            color: Color(0xFFD9EAF5),
          ),
        ),
      ],
    );
  }

  Widget _heroIcon(IconData icon, Color foreground, Color background) {
    final iconBackground = foreground == Colors.white
        ? background
        : foreground.withValues(alpha: 0.12);

    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: iconBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: foreground),
    );
  }

  String _heroScoreClassification(int score) {
    if (score <= 2) return 'Dependência muito baixa';
    if (score <= 4) return 'Dependência baixa';
    if (score == 5) return 'Dependência média';
    if (score <= 7) return 'Dependência elevada';
    return 'Dependência muito elevada';
  }

  Future<void> _loadHeroData() async {
    if (!_isLoggedIn || _heroFetching) return;

    _heroFetching = true;

    try {
      await Future.wait([_loadHeroSymptoms(), _loadHeroEnrollment()]);
    } finally {
      _heroFetching = false;
    }
  }

  Future<void> _loadHeroSymptoms() async {
    try {
      final symptoms = await _heroSintomaService.getSintomas(limit: 30);

      if (!mounted) return;

      setState(() {
        _heroSymptoms = symptoms;
        _heroSymptomsLoaded = true;
      });
    } catch (e) {
      debugPrint('Erro ao carregar histórico: $e');
    }
  }

  String get _heroCareDescription {
    switch (_heroCareStatus) {
      case 'em_espera':
        return 'Acompanhe sua solicitação de matrícula e prepare-se para os encontros.';
      case 'em_tratamento':
        return 'Acompanhe seus encontros, metas, avaliações e registros.';
      case 'pos_tratamento':
        return 'Continue acompanhando sua saúde após a conclusão dos encontros.';
      case 'encerrado':
        return 'Consulte seu histórico e continue cuidando da sua saúde.';
      case 'interrompido':
        return 'Consulte seu histórico e encontre apoio para retomar o tratamento.';
      case 'turma_concluida':
        return 'Consulte o histórico da sua participação no programa.';
      default:
        return 'Acompanhe suas metas, avaliações e registros.';
    }
  }

  String get _heroUnitName {
    final nome = _heroFollowUp?['upa_nome'] ?? _heroEnrollment?['upa_nome'];

    if (nome == null || nome.toString().trim().isEmpty) {
      return 'Unidade de acompanhamento';
    }

    return nome.toString();
  }

  Future<void> _openPostTreatment() async {
    final destino = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PosTratamentoScreen(
          userData: _userData,
          onNameUpdated: _updateUserName,
        ),
      ),
    );

    if (!mounted) return;

    await _loadHeroData();

    if (!mounted) return;

    if (destino == 'metas') {
      _scrollTo(_metasKey);
    } else if (destino == 'materiais') {
      _scrollTo(_materiaisKey);
    }
  }

  void _openMyCareRecords() {
    MeuAcompanhamentoModal.show(context);
  }

  Future<void> _loadHeroEnrollment() async {
    try {
      final response = await _heroEnrollmentService.getMyEnrollments();
      final care = await AuthService().verificarMatriculaAtiva();
      final raw = response['data'];

      if (raw is! List || care['canEnroll'] is! bool) {
        throw StateError('Situação assistencial indisponível.');
      }

      final enrollments = raw
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      Map<String, dynamic>? active;
      Map<String, dynamic>? waiting;

      for (final item in enrollments) {
        final status = item['status']?.toString();

        if (item['data_encerramento'] != null) continue;

        if (status == 'matriculado') {
          active ??= item;
        } else if (status == 'em_espera') {
          waiting ??= item;
        }
      }

      final rawFollowUp = care['acompanhamento'];

      Map<String, dynamic>? followUp = rawFollowUp is Map
          ? Map<String, dynamic>.from(rawFollowUp)
          : null;

      final historical = enrollments
          .where(
            (item) => [
              'encerrado',
              'interrompido',
            ].contains(item['status_acompanhamento']),
          )
          .toList();

      if (followUp == null && historical.isNotEmpty) {
        historical.sort((a, b) {
          final first = _heroParseDate(a['data_encerramento_acompanhamento']);
          final second = _heroParseDate(b['data_encerramento_acompanhamento']);

          return (second ?? DateTime(1900)).compareTo(first ?? DateTime(1900));
        });

        followUp = historical.first;
      }

      final followUpStatus =
          (followUp?['status_acompanhamento'] ?? followUp?['status'])
              ?.toString();

      final hasCompleted = enrollments.any(
        (item) => item['status'] == 'concluida',
      );

      final String careStatus;

      if (care['hasPostTreatment'] == true) {
        careStatus = 'pos_tratamento';
      } else if (active != null || followUpStatus == 'em_tratamento') {
        careStatus = 'em_tratamento';
      } else if (waiting != null) {
        careStatus = 'em_espera';
      } else if (followUpStatus == 'encerrado') {
        careStatus = 'encerrado';
      } else if (followUpStatus == 'interrompido') {
        careStatus = 'interrompido';
      } else if (hasCompleted) {
        careStatus = 'turma_concluida';
      } else {
        careStatus = 'sem_matricula';
      }

      final enrollment = active ?? waiting;
      Map<String, dynamic>? nextLesson;
      bool scheduleError = false;

      if (active != null && careStatus == 'em_tratamento') {
        final id = int.tryParse(active['id'].toString());

        if (id != null) {
          try {
            final schedule = await AuthService().getCronograma(id);
            final next = schedule['proxima_aula'];

            if (next is Map) {
              nextLesson = Map<String, dynamic>.from(next);
            }
          } catch (e) {
            scheduleError = true;
            debugPrint('Erro ao carregar cronograma: $e');
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _heroEnrollment = enrollment;
        _heroNextLesson = nextLesson;
        _heroScheduleError = scheduleError;
        _heroEnrollmentLoaded = true;
        _heroHasCompleted = hasCompleted;
        _heroFollowUp = followUp;
        _heroCareStatus = careStatus;
        _heroCanEnroll = care['canEnroll'] == true;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _heroEnrollmentLoaded = false;
        _heroCanEnroll = false;
        _heroCareStatus = 'indisponivel';
        _heroEnrollment = null;
        _heroNextLesson = null;
        _heroFollowUp = null;
        _heroHasCompleted = false;
        _heroScheduleError = true;
      });
    }
  }

  DateTime? _heroParseDate(dynamic value) {
    final raw = value?.toString() ?? '';
    final parts = raw.split('/');

    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);

      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }

    final parsed = DateTime.tryParse(raw);

    if (parsed == null) return null;

    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  String _heroFormatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _heroSymptomDescription() {
    if (!_heroSymptomsLoaded) {
      return 'Histórico ainda não disponível.';
    }

    if (_heroSymptoms.isEmpty) {
      return 'Nenhum registro realizado.';
    }

    final date = _heroParseDate(_heroSymptoms.first['data']);

    if (date == null) {
      return 'Consulte seus registros.';
    }

    return 'Último registro: ${_heroFormatDate(date)}';
  }

  Widget _buildHeroSymptomChart() {
    const accent = Color(0xFF8F4A2C);
    const fields = [
      'ansiedade',
      'irritabilidade',
      'insonia',
      'fome',
      'dificuldade_concentracao',
      'vontade_fumar',
    ];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final records = <DateTime, double>{};

    for (final item in _heroSymptoms) {
      final date = _heroParseDate(item['data']);
      if (date == null) continue;

      final values = fields
          .map((key) => double.tryParse(item[key]?.toString() ?? ''))
          .whereType<double>()
          .toList();

      if (values.isNotEmpty) {
        records[date] = values.reduce((a, b) => a + b) / values.length;
      }
    }

    final dates = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - 6 + index),
    );

    final weekValues = dates
        .map((date) => records[date])
        .whereType<double>()
        .toList();

    final maximum = weekValues.isEmpty
        ? 1.0
        : math.max(1.0, weekValues.reduce(math.max));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ÚLTIMOS 7 DIAS',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: dates.map((date) {
              final value = records[date];

              return Expanded(
                child: Tooltip(
                  message: value == null
                      ? '${_heroFormatDate(date)}: sem registro'
                      : '${_heroFormatDate(date)}: média ${value.toStringAsFixed(1)}',
                  child: Column(
                    children: [
                      SizedBox(
                        height: 30,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOutCubic,
                            width: 12,
                            height: value == null
                                ? 3
                                : 4 + (value / maximum).clamp(0.0, 1.0) * 26,
                            decoration: BoxDecoration(
                              color: value == null
                                  ? const Color(0xFFD9C7BC)
                                  : const Color(0xFFC97B63),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${date.day}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 9,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            weekValues.isEmpty
                ? 'Sem registros nesta semana'
                : 'Intensidade média dos sintomas',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroNextLesson() {
    if (_heroCareStatus == 'pos_tratamento') {
      final inicio = _heroParseDate(
        _heroFollowUp?['data_inicio_pos_tratamento'],
      );

      return _buildHeroModule(
        icon: Icons.medical_services_outlined,
        category: 'ACOMPANHAMENTO ASSISTENCIAL',
        title: 'Pós-tratamento',
        description: inicio == null
            ? '$_heroUnitName. Seu acompanhamento continua após a conclusão da turma.'
            : '$_heroUnitName. Pós-tratamento iniciado em ${_heroFormatDate(inicio)}.',
        action: 'Acessar meu pós-tratamento',
        background: const Color(0xFFD9F0E6),
        accent: _menta900,
        onTap: _openPostTreatment,
      );
    }

    if (['encerrado', 'interrompido'].contains(_heroCareStatus)) {
      final encerrado = _heroCareStatus == 'encerrado';

      return _buildHeroModule(
        icon: Icons.history_rounded,
        category: 'HISTÓRICO ASSISTENCIAL',
        title: encerrado
            ? 'Acompanhamento encerrado'
            : 'Acompanhamento interrompido',
        description: encerrado
            ? 'Seu histórico permanece disponível para consulta.'
            : 'Procure a equipe de saúde caso precise retomar o acompanhamento.',
        action: 'Consultar meus atendimentos',
        background: encerrado
            ? const Color(0xFFE1EDF6)
            : const Color(0xFFF2E2D7),
        accent: encerrado ? _heroBlue : _terra700,
        extra:
            _heroCanEnroll &&
                _heroParseDate(_heroFollowUp?['data_inicio_pos_tratamento']) !=
                    null &&
                _heroParseDate(
                      _heroFollowUp?['data_encerramento_acompanhamento'] ??
                          _heroFollowUp?['data_encerramento'],
                    ) !=
                    null &&
                int.tryParse(
                      '${_heroFollowUp?['acompanhamento_id'] ?? _heroFollowUp?['id']}',
                    ) !=
                    null
            ? FilledButton.icon(
                icon: const Icon(Icons.restart_alt_rounded, size: 20),
                label: const Text('Solicitar reabertura'),
                style: FilledButton.styleFrom(
                  backgroundColor: _terra700,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final id = int.parse(
                    '${_heroFollowUp?['acompanhamento_id'] ?? _heroFollowUp?['id']}',
                  );
                  await showDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      insetPadding: EdgeInsets.symmetric(
                        horizontal: MediaQuery.sizeOf(context).width < 400
                            ? 8
                            : MediaQuery.sizeOf(context).width < 800
                            ? 12
                            : 40,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: SingleChildScrollView(
                          child: SolicitacoesPosTratamentoWidget(
                            acompanhamentoId: id,
                            interrompido: true,
                            onAtualizar: _loadHeroEnrollment,
                          ),
                        ),
                      ),
                    ),
                  );
                  if (mounted) await _loadHeroEnrollment();
                },
              )
            : null,
        onTap: _openMyCareRecords,
      );
    }
    const accent = Color(0xFF426E8C);
    final lesson = _heroNextLesson;
    final enrollment = _heroEnrollment;
    final date = _heroParseDate(lesson?['data_formatada']);

    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];

    const weekdays = [
      'Segunda-feira',
      'Terça-feira',
      'Quarta-feira',
      'Quinta-feira',
      'Sexta-feira',
      'Sábado',
      'Domingo',
    ];

    final waiting = enrollment?['status'] == 'em_espera';

    final String title;
    final String description;

    if (!_heroEnrollmentLoaded) {
      title = 'Cronograma indisponível';
      description = 'Consulte suas matrículas para verificar os encontros.';
    } else if (waiting) {
      title = 'Aguardando confirmação';
      description = 'Sua matrícula está em análise.';
    } else if (enrollment == null && _heroHasCompleted) {
      title = 'Turma concluída';
      description = 'Consulte o histórico dos seus encontros.';
    } else if (enrollment == null) {
      title = 'Nenhuma turma ativa';
      description = 'Encontre uma turma para acompanhar os encontros.';
    } else if (_heroScheduleError) {
      title = 'Cronograma indisponível';
      description = 'Não foi possível consultar o próximo encontro.';
    } else if (lesson == null) {
      title = 'Nenhum encontro agendado';
      description = 'Consulte o cronograma da sua turma.';
    } else {
      title = lesson['numero'] == null
          ? 'Próximo encontro'
          : '${lesson['numero']}º encontro do programa';

      description =
          enrollment['upa_nome']?.toString() ?? 'Unidade de acompanhamento';
    }

    final canFind =
        _heroEnrollmentLoaded && enrollment == null && _heroCanEnroll;

    return Material(
      color: const Color(0xFFE1EDF6),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: canFind ? _openUPAScreen : _openMyEnrollments,
        hoverColor: accent.withValues(alpha: 0.06),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _heroIcon(
                    Icons.calendar_month_outlined,
                    accent,
                    accent.withValues(alpha: 0.16),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'PRÓXIMO ENCONTRO',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: accent,
                      ),
                    ),
                  ),
                  const Icon(Icons.north_east_rounded, color: accent, size: 16),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (date != null) ...[
                    Container(
                      width: 84,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            months[date.month - 1].toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                          Text(
                            date.day.toString().padLeft(2, '0'),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 27,
                              fontWeight: FontWeight.w600,
                              color: accent,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            weekdays[date.weekday - 1],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (lesson?['horario'] != null) ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_outlined,
                                size: 15,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  lesson!['horario'].toString(),
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11,
                                    color: _textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                        ],
                        Text(
                          description,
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
                ],
              ),
              const SizedBox(height: 8),
              Divider(color: accent.withValues(alpha: 0.18)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      canFind
                          ? 'Encontrar uma turma'
                          : 'Consultar minhas matrículas',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  const _HeroAnimatedArrow(color: accent),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _heroScoreColor(int score) {
    if (score <= 2) return const Color(0xFF2E8B6A);
    if (score <= 4) return const Color(0xFF789B36);
    if (score == 5) return const Color(0xFFD18A28);
    if (score <= 7) return const Color(0xFFC96D43);
    return const Color(0xFFBF554D);
  }

  IconData _heroScoreIcon(int score) {
    if (score <= 2) return Icons.emoji_emotions_outlined;
    if (score <= 4) return Icons.sentiment_satisfied_outlined;
    if (score == 5) return Icons.sentiment_neutral_outlined;
    if (score <= 7) return Icons.sentiment_dissatisfied_outlined;
    return Icons.sentiment_very_dissatisfied_outlined;
  }

  Widget _buildHeroFagerstromResult(int? score) {
    const accent = Color(0xFF65568D);
    final color = score == null ? accent : _heroScoreColor(score);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: animation, child: child),
                    );
                  },
                  child: Icon(
                    score == null
                        ? Icons.assignment_outlined
                        : _heroScoreIcon(score),
                    key: ValueKey(score),
                    size: 34,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      score == null ? 'AVALIAÇÃO PENDENTE' : 'SUA PONTUAÇÃO',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 5),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        score == null ? '6 perguntas' : '$score de 10',
                        key: ValueKey(score),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      score == null
                          ? 'Teste ainda não realizado'
                          : _heroScoreClassification(score),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: score == null ? _textSecondary : color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: (score ?? 0).toDouble()),
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeInOutCubic,
            builder: (context, value, child) {
              return Row(
                children: List.generate(10, (index) {
                  final progress = (value - index).clamp(0.0, 1.0).toDouble();

                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: index == 9 ? 0 : 3),
                      height: 8,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          const Color(0xFFD5CEE7),
                          color,
                          progress,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Muito baixa',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    color: accent,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Muito elevada',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroTools(double availableWidth) {
    final rawScore = int.tryParse(
      _userData['scoreFagestrom']?.toString() ?? '',
    );

    final score = rawScore != null && rawScore >= 0 && rawScore <= 10
        ? rawScore
        : null;

    final fagerstrom = _buildHeroModule(
      icon: Icons.assignment_turned_in_outlined,
      category: 'TESTE DE FAGERSTRÖM',
      title: 'Minha dependência',
      description: _heroFagerstromDescription(score),
      action: score == null ? 'Realizar teste' : 'Refazer teste',
      background: const Color(0xFFE8E5F4),
      accent: const Color(0xFF65568D),
      onTap: _openFagerstrom,
      extra: _buildHeroFagerstromResult(score),
    );
    final symptoms = _buildHeroModule(
      icon: Icons.monitor_heart_outlined,
      category: 'DIÁRIO DE SINTOMAS',
      title: 'Meus sintomas',
      description: _heroSymptomDescription(),
      extra: _buildHeroSymptomChart(),
      action: 'Acessar diário',
      background: const Color(0xFFF2E2D7),
      accent: const Color(0xFF8F4A2C),
      onTap: _openSintomas,
    );

    final tools = availableWidth < 540
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [fagerstrom, const SizedBox(height: 10), symptoms],
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: fagerstrom),
                const SizedBox(width: 10),
                Expanded(child: symptoms),
              ],
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [tools, const SizedBox(height: 10), _buildHeroNextLesson()],
    );
  }

  Widget _buildHeroModule({
    required IconData icon,
    required String category,
    required String title,
    required String description,
    required String action,
    required Color background,
    required Color accent,
    required VoidCallback onTap,
    Widget? extra,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: accent.withValues(alpha: 0.09),
        splashColor: accent.withValues(alpha: 0.12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.20)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _heroIcon(icon, accent, accent.withValues(alpha: 0.16)),
                      const Spacer(),
                      Icon(Icons.north_east_rounded, color: accent, size: 16),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    category,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: accent,
                    ),
                  ),
                  if (title.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        height: 1.6,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                  if (extra != null) ...[const SizedBox(height: 10), extra],
                ],
              ),
              Column(
                children: [
                  const SizedBox(height: 12),
                  Divider(color: accent.withValues(alpha: 0.18)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          action,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                      _HeroAnimatedArrow(color: accent),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroEnrollments(double availableWidth) {
    return _buildHeroSupportCard(
      icon: Icons.groups_outlined,
      category: 'ACOMPANHAMENTO EM GRUPO',
      title: _heroCareStatus == 'pos_tratamento'
          ? 'Minha trajetória no programa'
          : 'Turmas de apoio',
      description: _heroCareStatus == 'pos_tratamento'
          ? 'Consulte as matrículas e os encontros que fizeram parte do seu tratamento.'
          : _heroCareStatus == 'em_espera'
          ? 'Acompanhe a confirmação da sua matrícula.'
          : _heroCareStatus == 'em_tratamento'
          ? 'Consulte sua turma, frequência e histórico de matrículas.'
          : 'Consulte suas matrículas e as unidades disponíveis no programa.',
      background: const Color(0xFFD9F0E6),
      borderColor: const Color(0xFFB8D9CA),
      accent: const Color(0xFF2F7A63),
      actions: _buildHeroEnrollmentButtons(availableWidth - 32),
    );
  }

  Widget _buildHeroSupportCard({
    required IconData icon,
    required String category,
    required String title,
    required String description,
    required Color background,
    required Color borderColor,
    required Color accent,
    required Widget actions,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _heroIcon(icon, accent, accent.withValues(alpha: 0.16)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.5,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 8),
              actions,
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroEnrollmentButtons(double availableWidth) {
    const accent = Color(0xFF2F7A63);

    final first = _heroSmallButton(
      'Encontrar turmas',
      Icons.location_on_outlined,
      accent,
      _openUPAScreen,
      filled: true,
    );

    final second = _heroSmallButton(
      'Minhas matrículas',
      Icons.assignment_outlined,
      accent,
      _openMyEnrollments,
    );

    if (!_heroCanEnroll) {
      return SizedBox(width: double.infinity, child: second);
    }

    if (availableWidth < 420) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 6), second],
      );
    }

    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 8),
        Expanded(child: second),
      ],
    );
  }

  Widget _heroSmallButton(
    String label,
    IconData icon,
    Color accent,
    VoidCallback onTap, {
    bool filled = false,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        backgroundColor: filled ? accent : Colors.white,
        foregroundColor: filled ? Colors.white : accent,
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildHeroMaterials() {
    const accent = Color(0xFF3D6782);

    return _buildHeroSupportCard(
      icon: Icons.menu_book_outlined,
      category: 'INFORMAÇÃO E ORIENTAÇÃO',
      title: 'Materiais de apoio',
      description:
          'Consulte guias, vídeos e orientações sobre o processo de parar de fumar.',
      background: const Color(0xFFE1EDF6),
      borderColor: const Color(0xFFC4D9E8),
      accent: accent,
      actions: _heroSmallButton(
        'Explorar materiais',
        Icons.arrow_forward_rounded,
        accent,
        () => _scrollTo(_materiaisKey),
        filled: true,
      ),
    );
  }

  Widget _buildGoalsSection(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final isMobile = width < 768;
    final padding = isMobile
        ? 16.0
        : width < 1200
        ? 32.0
        : 50.0;
    return Container(
      key: _metasKey,
      width: double.infinity,
      color: _goalsBackground,
      padding: EdgeInsets.fromLTRB(
        padding,
        isMobile ? 66 : 100,
        padding,
        isMobile ? 66 : 100,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 14),
                child: _buildSectionHeading(
                  number: '01',
                  eyebrow: 'ACOMPANHAMENTO PESSOAL',
                  title: 'Minhas metas',
                  description: 'Seus indicadores e conquistas em um só lugar.',
                  icon: Icons.flag_outlined,
                  accent: const Color(0xFF8F4A2C),
                  isMobile: isMobile,
                ),
              ),
              SizedBox(height: isMobile ? 30 : 42),
              HomeMetasWidget(userData: _userData, onRefresh: _carregarDados),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMaterialsSection(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final isMobile = width < 768;
    final padding = isMobile
        ? 16.0
        : width < 1200
        ? 32.0
        : 50.0;
    return Container(
      key: _materiaisKey,
      width: double.infinity,
      color: _materialsBackground,
      padding: EdgeInsets.fromLTRB(
        padding,
        isMobile ? 66 : 100,
        padding,
        isMobile ? 66 : 100,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 14),
                child: _buildSectionHeading(
                  number: _isLoggedIn ? '02' : '01',
                  eyebrow: 'CONTEÚDOS E ORIENTAÇÕES',
                  title: 'Materiais de apoio',
                  description:
                      'Guias, vídeos e informações para consultar durante o acompanhamento.',
                  icon: Icons.menu_book_outlined,
                  accent: const Color(0xFF426E8C),
                  isMobile: isMobile,
                  trailing: const _SectionInfoChip(
                    icon: Icons.library_books_outlined,
                    label: '6 recursos disponíveis',
                    background: _terra50,
                    foreground: _terra700,
                  ),
                ),
              ),
              SizedBox(height: isMobile ? 30 : 42),
              HomeMateriaisWidget(isLoggedIn: _isLoggedIn),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAboutSection(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final isMobile = width < 768;
    final padding = isMobile
        ? 16.0
        : width < 1200
        ? 32.0
        : 50.0;
    return Container(
      key: _sobreKey,
      width: double.infinity,
      color: _aboutBackground,
      padding: EdgeInsets.fromLTRB(
        padding,
        isMobile ? 66 : 100,
        padding,
        isMobile ? 74 : 112,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 14),
                child: _buildSectionHeading(
                  number: _isLoggedIn ? '03' : '02',
                  eyebrow: 'CONHEÇA O DESFUMO',
                  title: 'Sobre o programa',
                  description:
                      'Entenda como funcionam as turmas de apoio e os recursos disponíveis.',
                  icon: Icons.health_and_safety_outlined,
                  accent: const Color(0xFF65568D),
                  isMobile: isMobile,
                ),
              ),
              SizedBox(height: isMobile ? 30 : 42),
              const HomeSobreWidget(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeading({
    required String number,
    required String eyebrow,
    required String title,
    required String description,
    required IconData icon,
    required Color accent,
    required bool isMobile,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.12)),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                eyebrow,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              number,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                height: 1,
                color: accent.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
        SizedBox(height: isMobile ? 15 : 18),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: isMobile ? 25 : 32,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.7,
            height: 1.12,
            color: _textPrimary,
          ),
        ),
        SizedBox(height: isMobile ? 15 : 18),
        LayoutBuilder(
          builder: (context, constraints) {
            if (isMobile || constraints.maxWidth < 780) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      height: 1.7,
                      color: _textSecondary,
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(height: 17),
                    trailing,
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      height: 1.7,
                      color: _textSecondary,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 24), trailing],
              ],
            );
          },
        ),
        const SizedBox(height: 27),
        Stack(
          children: [
            Container(
              height: 1,
              width: double.infinity,
              color: accent.withValues(alpha: 0.20),
            ),
            Container(
              width: isMobile ? 54 : 78,
              height: 3,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuestHeader(BoxConstraints constraints) {
    final isMobile = constraints.maxWidth < 768;
    final isTablet = constraints.maxWidth >= 768 && constraints.maxWidth < 1200;

    final horizontalPadding = isMobile ? 12.0 : (isTablet ? 32.0 : 50.0);

    return Container(
      color: _bgBase,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + (isMobile ? 6 : 12),
        left: horizontalPadding,
        right: horizontalPadding,
        bottom: isMobile ? 6 : 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 6 : 8),
                decoration: BoxDecoration(
                  color: _menta50,
                  borderRadius: BorderRadius.circular(35),
                ),
                child: Icon(
                  Icons.smoke_free_outlined,
                  color: _menta900,
                  size: isMobile ? 21 : 28,
                ),
              ),
              SizedBox(width: isMobile ? 8 : 12),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DESFUMO',
                    style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: isMobile ? 21 : 26,
                      fontWeight: FontWeight.w400,
                      letterSpacing: isMobile ? 0.6 : 1,
                      height: 1,
                      color: _textPrimary,
                    ),
                  ),
                  Text(
                    'Apoio ao Tabagismo',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: _textSecondary,
                      fontSize: isMobile ? 9 : 12,
                      letterSpacing: isMobile ? 0.3 : 0,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          _buildGuestMenu(),
        ],
      ),
    );
  }

  Widget _buildGuestMenu() {
    final isMobile = MediaQuery.of(context).size.width < 768;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: _menta50,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _menta300, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openLogin,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.login_outlined,
                  color: _menta900,
                  size: isMobile ? 16 : 18,
                ),
                const SizedBox(width: 8),
                Text(
                  isMobile ? 'Entrar' : 'Entrar / Cadastrar',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: _textPrimary,
                    fontSize: isMobile ? 12 : 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  const _SectionInfoChip({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: foreground.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeGeometricPainter extends CustomPainter {
  final bool isMobile;

  const _HomeGeometricPainter({required this.isMobile});

  void _rings(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    int count,
  ) {
    for (int index = count; index >= 1; index--) {
      final currentRadius = radius * index / count;

      canvas.drawCircle(
        center,
        currentRadius,
        Paint()
          ..color = color.withValues(alpha: 0.045)
          ..style = PaintingStyle.fill,
      );

      canvas.drawCircle(
        center,
        currentRadius,
        Paint()
          ..color = color.withValues(alpha: 0.17)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final scale = isMobile ? 0.78 : 1.0;

    _rings(
      canvas,
      Offset(size.width * 1.02, -35),
      370 * scale,
      const Color(0xFF729AB7),
      4,
    );

    _rings(
      canvas,
      Offset(-45, size.height * 0.95),
      320 * scale,
      const Color(0xFF5FB89A),
      4,
    );

    _rings(
      canvas,
      Offset(size.width * 0.73, size.height + 85),
      265 * scale,
      const Color(0xFF8E7FBF),
      3,
    );

    _rings(
      canvas,
      Offset(size.width * 0.32, -135),
      230 * scale,
      const Color(0xFF729AB7),
      3,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HomeGeometricPainter oldDelegate) {
    return oldDelegate.isMobile != isMobile;
  }
}

class _HeroGoalPainter extends CustomPainter {
  const _HeroGoalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int index = 1; index <= 4; index++) {
      canvas.drawCircle(Offset(size.width + 30, -10), index * 52.0, paint);
    }

    for (int index = 1; index <= 3; index++) {
      canvas.drawCircle(Offset(-40, size.height + 20), index * 58.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroGoalPainter oldDelegate) => false;
}

class _HeroAnimatedArrow extends StatefulWidget {
  final Color color;

  const _HeroAnimatedArrow({required this.color});

  @override
  State<_HeroAnimatedArrow> createState() => _HeroAnimatedArrowState();
}

class _HeroAnimatedArrowState extends State<_HeroAnimatedArrow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedSlide(
        offset: Offset(_hovered ? 0.18 : 0, 0),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: Icon(Icons.arrow_forward_rounded, size: 17, color: widget.color),
      ),
    );
  }
}

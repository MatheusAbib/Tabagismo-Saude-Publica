import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/widgets/header/modals/login_cadastro_widget.dart';
import 'package:tabagismo_app/widgets/footer_widget.dart';
import 'package:tabagismo_app/widgets/loading_overlay.dart';

class SobreScreen extends StatefulWidget {
  const SobreScreen({super.key});

  @override
  State<SobreScreen> createState() => _SobreScreenState();
}

class _SobreScreenState extends State<SobreScreen> {
  static const Color _cream = Color(0xFFFAF8F3);
  static const Color _paper = Color(0xFFFCFBF8);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _ink = Color(0xFF333333);
  static const Color _body = Color(0xFF4E4E4E);
  static const Color _muted = Color(0xFF8A8A85);
  static const Color _border = Color(0xFFE4E0D6);
  static const Color _mint = Color(0xFFD9F0E6);
  static const Color _mintBorder = Color(0xFFB8E4D2);
  static const Color _green = Color(0xFF2F7A63);
  static const Color _terra = Color(0xFFF2D9CC);
  static const Color _terraDark = Color(0xFF8F4A2C);
  static const Color _lavender = Color(0xFFE8E5F4);
  static const Color _lavenderDark = Color(0xFF65568D);
  static const Color _blue = Color(0xFFE1EDF6);
  static const Color _blueDark = Color(0xFF426E8C);
  static const Color _sage = Color(0xFFE5EEDC);
  static const Color _sageDark = Color(0xFF54734B);

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarPagina();
    });
  }

  Future<void> _carregarPagina() async {
    if (!mounted) return;

    try {
      await Future.wait([
        precacheImage(const AssetImage('assets/textures/grain.png'), context),
        if (MediaQuery.sizeOf(context).width >= 768)
          precacheImage(const AssetImage('assets/images/MEDICO.png'), context),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  double _paddingFor(double width) {
    if (width < 600) return 16;
    if (width < 900) return 24;
    return 32;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final small = width < 768;
    final horizontalPadding = small ? 12.0 : (width < 1200 ? 24.0 : 50.0);

    return LoadingOverlay(
      isLoading: _isLoading,
      message: 'Carregando...',
      child: Scaffold(
        backgroundColor: _paper,
        resizeToAvoidBottomInset: false,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: const Color(0xFFFFFDF9),
              surfaceTintColor: Colors.transparent,
              toolbarHeight: small ? 57 : 76,
              titleSpacing: 0,
              automaticallyImplyLeading: false,
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFDF9),
                  border: Border(bottom: BorderSide(color: Color(0xFFDEDCD5))),
                ),
              ),
              title: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Row(
                  children: [
                    Expanded(child: _buildHeaderLogo(small)),
                    const SizedBox(width: 12),
                    if (small)
                      _buildMobileAuthButton()
                    else ...[
                      TextButton.icon(
                        onPressed: () => _showAuthModal(context, initialTab: 0),
                        icon: const Icon(Icons.login_outlined, size: 19),
                        label: const Text('Entrar'),
                        style: TextButton.styleFrom(
                          foregroundColor: _blueDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        width: 1,
                        height: 36,
                        color: const Color(0xFFE6E5DF),
                      ),
                      const SizedBox(width: 14),
                      ElevatedButton.icon(
                        onPressed: () => _showAuthModal(context, initialTab: 1),
                        icon: const Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 19,
                        ),
                        label: const Text('Criar minha conta'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _blueDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildHeroSection(context),
                  _buildSobreSection(context),
                  _buildBeneficiosSection(context),
                  _buildProgramaInfoSection(context),
                  _buildFinalSection(context),
                  const FooterWidget(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderLogo(bool small) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: small ? 37 : 48,
          height: small ? 37 : 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _blueDark,
            borderRadius: BorderRadius.circular(small ? 10 : 13),
          ),
          child: Icon(
            Icons.smoke_free_outlined,
            color: Colors.white,
            size: small ? 22 : 28,
          ),
        ),
        SizedBox(width: small ? 8 : 12),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DESFUMO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'BebasNeue',
                  fontSize: small ? 23 : 31,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.7,
                  color: _ink,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Apoio ao Tabagismo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFF667078),
                  fontSize: small ? 9 : 11,
                  fontFamily: 'Inter',
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileAuthButton() {
    final compact = MediaQuery.sizeOf(context).width < 380;

    return ElevatedButton.icon(
      onPressed: () => _showAuthModal(context, initialTab: 0),
      icon: const Icon(Icons.login_outlined, size: 16),
      label: Text(compact ? 'Entrar' : 'Entrar / Cadastrar'),
      style: ElevatedButton.styleFrom(
        backgroundColor: _blueDark,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: 10,
        ),
        minimumSize: const Size(0, 36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showAuthModal(BuildContext context, {int initialTab = 0}) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final isSmallMobile = MediaQuery.of(context).size.width < 400;
    final authModal = AuthModal(initialTab: initialTab);

    authModal.tabIndexNotifier.value = initialTab;

    showBlurGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(
          child: ValueListenableBuilder(
            valueListenable: authModal.tabIndexNotifier,
            builder: (context, tabIndex, child) {
              final isCadastro = tabIndex == 1;

              return Container(
                width: isMobile ? double.infinity : 500,
                height: isMobile && isCadastro ? double.infinity : null,
                margin: isMobile
                    ? (isCadastro
                          ? EdgeInsets.zero
                          : EdgeInsets.all(isSmallMobile ? 8 : 12))
                    : const EdgeInsets.all(20),
                constraints: BoxConstraints(
                  maxHeight: isMobile && isCadastro
                      ? double.infinity
                      : (isMobile
                            ? MediaQuery.of(context).size.height * 0.95
                            : 880),
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF9),
                  borderRadius: isMobile && isCadastro
                      ? BorderRadius.zero
                      : BorderRadius.circular(28),
                ),
                child: Padding(
                  padding: isMobile
                      ? (isCadastro
                            ? EdgeInsets.zero
                            : EdgeInsets.all(isSmallMobile ? 8 : 12))
                      : const EdgeInsets.all(20),
                  child: Material(color: Colors.transparent, child: authModal),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildHeroSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 920;
    final small = width < 480;
    final padding = _paddingFor(width);

    final titleSize = small
        ? 30.0
        : mobile
        ? 36.0
        : width < 1200
        ? 40.0
        : 46.0;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _eyebrow(
          'PROGRAMA DE APOIO AO TABAGISMO',
          Icons.health_and_safety_outlined,
          _green,
          _white,
          _mintBorder,
        ),
        const SizedBox(height: 30),
        Text(
          'Tratamento e acompanhamento do tabagismo.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: titleSize,
            fontWeight: FontWeight.w600,
            height: 1.18,
            letterSpacing: -0.9,
            color: _ink,
          ),
        ),
        const SizedBox(height: 23),
        Container(
          width: 58,
          height: 3,
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(height: 23),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 490),
          child: Text(
            'Consulte turmas de apoio, realize sua matrícula e acompanhe suas metas, sintomas e nível de dependência da nicotina.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.65,
              color: _body,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _actionButton(
              'Criar minha conta',
              Icons.arrow_forward,
              () => _showAuthModal(context, initialTab: 1),
              primary: true,
            ),
            _actionButton(
              'Já tenho conta',
              Icons.login_outlined,
              () => _showAuthModal(context, initialTab: 0),
              primary: false,
            ),
          ],
        ),
        const SizedBox(height: 34),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _heroFeature(
              Icons.groups_outlined,
              'Grupos de apoio',
              _mint,
              _green,
            ),
            _heroFeature(
              Icons.medical_services_outlined,
              'Equipe profissional',
              _blue,
              _blueDark,
            ),
          ],
        ),
      ],
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: _cream),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: const _SobrePatternPainter(),
                  isComplex: true,
                  willChange: false,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.12,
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
              padding,
              mobile ? 52 : 92,
              padding,
              mobile ? 66 : 106,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1600),
                child: mobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          content,
                          const SizedBox(height: 45),
                          _buildDoctorVisual(true),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 6, child: content),
                          const SizedBox(width: 32),
                          Expanded(flex: 5, child: _buildDoctorVisual(false)),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorVisual(bool mobile) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (MediaQuery.sizeOf(context).width < 768) {
          return const SizedBox.shrink();
        }

        final width = constraints.maxWidth;
        final height = 570.0;

        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: width * 0.09,
                right: width * 0.07,
                top: height * 0.07,
                bottom: height * 0.045,
                child: Container(
                  decoration: BoxDecoration(
                    color: _mint,
                    borderRadius: BorderRadius.circular(38),
                    border: Border.all(color: _mintBorder, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(37),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const RepaintBoundary(
                          child: CustomPaint(
                            painter: _DoctorBackgroundPainter(),
                            isComplex: true,
                            willChange: false,
                          ),
                        ),
                        IgnorePointer(
                          child: Opacity(
                            opacity: 0.12,
                            child: Image.asset(
                              'assets/textures/grain.png',
                              repeat: ImageRepeat.repeat,
                              alignment: Alignment.topLeft,
                              filterQuality: FilterQuality.none,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: height * 0.025,
                left: width * 0.14,
                child: Transform.rotate(
                  angle: -0.13,
                  child: Container(
                    width: width * 0.16,
                    height: width * 0.16,
                    decoration: BoxDecoration(
                      color: _terra,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xFFE8C4B3)),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: width * 0.005,
                bottom: height * 0.06,
                child: Transform.rotate(
                  angle: 0.15,
                  child: Container(
                    width: width * 0.18,
                    height: width * 0.18,
                    decoration: BoxDecoration(
                      color: _lavender,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: const Color(0xFFD8D2EB)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: width * 0.10,
                right: width * 0.09,
                top: height * 0.005,
                bottom: height * 0.05,
                child: Image.asset(
                  'assets/images/MEDICO.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              Positioned(
                left: 0,
                bottom: height * 0.13,
                child: _doctorInfoCard(
                  Icons.groups_2_outlined,
                  'Grupos de apoio',
                  'Encontros em grupo',
                  _green,
                  _white,
                  mobile,
                ),
              ),
              Positioned(
                right: -20,
                top: height * 0.11,
                child: _doctorInfoCard(
                  Icons.medical_services_outlined,
                  'Orientação profissional',
                  'Acompanhamento em saúde',
                  _lavenderDark,
                  _lavender,
                  mobile,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _doctorInfoCard(
    IconData icon,
    String title,
    String subtitle,
    Color accent,
    Color background,
    bool mobile,
  ) {
    return Container(
      constraints: BoxConstraints(maxWidth: mobile ? 190 : 230),
      padding: EdgeInsets.all(mobile ? 11 : 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: background == _white ? _border : const Color(0xFFD8D2EB),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: mobile ? 31 : 37,
            height: mobile ? 31 : 37,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: mobile ? 17 : 20),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: mobile ? 10 : 12,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: mobile ? 9 : 10,
                    height: 1.35,
                    color: _body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFeature(
    IconData icon,
    String label,
    Color background,
    Color foreground,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 33,
          height: 33,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: foreground),
        ),
        const SizedBox(width: 9),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _body,
          ),
        ),
      ],
    );
  }

  Widget _buildSobreSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 900;
    final padding = _paddingFor(width);

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('01', 'CONHEÇA O PROGRAMA', _lavenderDark),
        const SizedBox(height: 19),
        Text(
          'O que é o Desfumo?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: mobile ? 25 : 32,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: _ink,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'O Desfumo é um programa de apoio para pessoas que desejam parar de fumar. Ele reúne orientação profissional, atividades em grupo e materiais educativos em um mesmo ambiente.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.65,
            color: _body,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Pela plataforma, você pode conhecer as turmas disponíveis, realizar sua matrícula e utilizar recursos para acompanhar seu progresso.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.65,
            color: _body,
          ),
        ),
      ],
    );

    final details = Column(
      children: [
        _aboutDetail(
          '01',
          Icons.health_and_safety_outlined,
          'Acompanhamento profissional',
          'Orientações e acompanhamento durante o processo de parar de fumar.',
          _mint,
          _green,
        ),
        const SizedBox(height: 12),
        _aboutDetail(
          '02',
          Icons.groups_outlined,
          'Encontros em grupo',
          'Espaço para conversar sobre dificuldades, experiências e estratégias.',
          _lavender,
          _lavenderDark,
        ),
        const SizedBox(height: 12),
        _aboutDetail(
          '03',
          Icons.menu_book_outlined,
          'Materiais de orientação',
          'Conteúdos para consultar e utilizar durante o acompanhamento.',
          _blue,
          _blueDark,
        ),
      ],
    );

    return Container(
      width: double.infinity,
      color: _white,
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: mobile ? 72 : 112,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: mobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [intro, const SizedBox(height: 36), details],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 5, child: intro),
                    const SizedBox(width: 85),
                    Expanded(flex: 5, child: details),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _aboutDetail(
    String number,
    IconData icon,
    String title,
    String description,
    Color background,
    Color accent,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: accent.withValues(alpha: 0.13)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: _white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 24, color: accent),
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  number,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.6,
                    color: _body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeneficiosSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 900;
    final padding = _paddingFor(width);

    final benefits = [
      _BenefitData(
        'Apoio em grupo',
        'Converse com pessoas que também estão tentando parar de fumar, compartilhe dificuldades e conheça outras estratégias.',
        Icons.groups_outlined,
        _mint,
        _green,
      ),
      _BenefitData(
        'Acompanhamento profissional',
        'Receba orientações de profissionais de saúde durante as etapas do tratamento.',
        Icons.medical_services_outlined,
        _lavender,
        _lavenderDark,
      ),
      _BenefitData(
        'Suporte psicológico',
        'Conheça formas de lidar com a vontade de fumar e com as mudanças de comportamento.',
        Icons.psychology_outlined,
        _blue,
        _blueDark,
      ),
      _BenefitData(
        'Economia financeira',
        'Reduzir ou interromper o consumo de cigarros também pode diminuir seus gastos mensais.',
        Icons.account_balance_wallet_outlined,
        _terra,
        _terraDark,
      ),
      _BenefitData(
        'Saúde e qualidade de vida',
        'Parar de fumar reduz riscos à saúde e traz benefícios que começam após a interrupção do consumo.',
        Icons.favorite_border,
        _sage,
        _sageDark,
      ),
      _BenefitData(
        'Acompanhamento de metas',
        'Registre seus objetivos, acompanhe seu progresso e consulte suas conquistas ao longo do processo.',
        Icons.flag_outlined,
        const Color(0xFFF3E8D9),
        const Color(0xFF956B3E),
      ),
    ];

    return Container(
      width: double.infinity,
      color: _cream,
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: mobile ? 72 : 108,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionLabel('02', 'POR QUE PARTICIPAR', _terraDark),
              const SizedBox(height: 18),
              Text(
                'Recursos e benefícios do programa',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: mobile ? 25 : 32,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 15),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 650),
                child: Text(
                  'Conheça os recursos oferecidos durante o tratamento e as atividades de acompanhamento.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.7,
                    color: _body,
                  ),
                ),
              ),
              const SizedBox(height: 38),
              LayoutBuilder(
                builder: (context, constraints) {
                  final available = constraints.maxWidth;
                  final columns = available >= 1080
                      ? 3
                      : available >= 650
                      ? 2
                      : 1;
                  final gap = 16.0;
                  final cardWidth = (available - gap * (columns - 1)) / columns;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (int i = 0; i < benefits.length; i++)
                        SizedBox(
                          width: cardWidth,
                          child: _benefitCard(
                            benefits[i],
                            i,
                            columns == 3 ? 235 : null,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefitCard(_BenefitData benefit, int index, double? minHeight) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight ?? 0),
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: benefit.background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: benefit.accent.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _white.withValues(alpha: 0.66),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(benefit.icon, color: benefit.accent, size: 25),
              ),
              Text(
                '0${index + 1}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: benefit.accent.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Text(
            benefit.title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            benefit.description,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.65,
              color: _body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgramaInfoSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 900;
    final padding = _paddingFor(width);

    final steps = [
      _StepData(
        '01',
        'Cadastro',
        'Crie sua conta para acessar a plataforma.',
        Icons.person_add_alt_1_outlined,
        _mint,
        _green,
      ),
      _StepData(
        '02',
        'Matrícula',
        'Consulte as unidades e escolha uma turma disponível.',
        Icons.event_available_outlined,
        _blue,
        _blueDark,
      ),
      _StepData(
        '03',
        'Acompanhamento',
        'Participe dos encontros e acompanhe suas metas.',
        Icons.groups_outlined,
        _lavender,
        _lavenderDark,
      ),
      _StepData(
        '04',
        'Continuidade',
        'Consulte seus registros e continue utilizando os materiais.',
        Icons.trending_up_outlined,
        _terra,
        _terraDark,
      ),
    ];

    return Container(
      width: double.infinity,
      color: _white,
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: mobile ? 72 : 110,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionLabel('03', 'COMO FUNCIONA', _blueDark),
              const SizedBox(height: 19),
              Text(
                'Etapas de participação',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: mobile ? 25 : 32,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 650),
                child: Text(
                  'O processo inclui cadastro, matrícula em uma turma, participação nos encontros e acompanhamento de metas.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.7,
                    color: _body,
                  ),
                ),
              ),
              const SizedBox(height: 42),
              LayoutBuilder(
                builder: (context, constraints) {
                  final available = constraints.maxWidth;
                  final columns = available >= 1050
                      ? 4
                      : available >= 620
                      ? 2
                      : 1;
                  final gap = 16.0;
                  final cardWidth = (available - gap * (columns - 1)) / columns;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (int i = 0; i < steps.length; i++)
                        SizedBox(width: cardWidth, child: _stepCard(steps[i])),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepCard(_StepData step) {
    return Container(
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                step.number,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: step.accent,
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: step.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(step.icon, size: 23, color: step.accent),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            width: 34,
            height: 2,
            color: step.accent.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 18),
          Text(
            step.title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            step.description,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.65,
              color: _body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinalSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 800;
    final padding = _paddingFor(width);

    return Container(
      width: double.infinity,
      color: _white,
      padding: EdgeInsets.fromLTRB(padding, 0, padding, mobile ? 72 : 110),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(mobile ? 28 : 58),
            decoration: BoxDecoration(
              color: _blue,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFC8DFEE)),
            ),
            child: mobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _finalIcon(),
                      const SizedBox(height: 22),
                      _finalContent(),
                      const SizedBox(height: 26),
                      _actionButton(
                        'Criar minha conta',
                        Icons.arrow_forward,
                        () => _showAuthModal(context, initialTab: 1),
                        primary: true,
                        background: _blueDark,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _finalIcon(),
                      const SizedBox(width: 30),
                      const Expanded(child: _FinalText()),
                      const SizedBox(width: 24),
                      _actionButton(
                        'Criar minha conta',
                        Icons.arrow_forward,
                        () => _showAuthModal(context, initialTab: 1),
                        primary: true,
                        background: _blueDark,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _finalIcon() {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: _white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Icon(Icons.how_to_reg_outlined, size: 35, color: _blueDark),
    );
  }

  Widget _finalContent() {
    return const _FinalText();
  }

  Widget _sectionLabel(String number, String label, Color accent) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          number,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: accent,
          ),
        ),
        const SizedBox(width: 12),
        Container(width: 25, height: 1, color: accent.withValues(alpha: 0.45)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: accent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _eyebrow(
    String label,
    IconData icon,
    Color foreground,
    Color background,
    Color border,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    required bool primary,
    Color background = _green,
  }) {
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );

    if (primary) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: _white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: style,
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: _ink,
        side: const BorderSide(color: _mintBorder),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: style,
      ),
    );
  }
}

class _FinalText extends StatelessWidget {
  const _FinalText();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Cadastro no programa',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            height: 1.15,
            color: Color(0xFF333333),
          ),
        ),
        SizedBox(height: 12),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 530),
          child: Text(
            'Crie sua conta para consultar turmas disponíveis, realizar sua matrícula e acessar os recursos de acompanhamento.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.7,
              color: Color(0xFF4E4E4E),
            ),
          ),
        ),
      ],
    );
  }
}

class _BenefitData {
  final String title;
  final String description;
  final IconData icon;
  final Color background;
  final Color accent;

  const _BenefitData(
    this.title,
    this.description,
    this.icon,
    this.background,
    this.accent,
  );
}

class _StepData {
  final String number;
  final String title;
  final String description;
  final IconData icon;
  final Color background;
  final Color accent;

  const _StepData(
    this.number,
    this.title,
    this.description,
    this.icon,
    this.background,
    this.accent,
  );
}

class _SobrePatternPainter extends CustomPainter {
  const _SobrePatternPainter();

  void _drawGroup(
    Canvas canvas,
    Offset center,
    double side,
    double rotation,
    Color color,
    int layers,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final fill = Paint()
      ..color = color.withValues(alpha: 0.045)
      ..style = PaintingStyle.fill;

    final stroke = Paint()
      ..color = color.withValues(alpha: 0.19)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (var i = 0; i < layers; i++) {
      final dimension = side * (1 - i * 0.19);

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: dimension,
          height: dimension,
        ),
        Radius.circular(dimension * 0.12),
      );

      if (i == 0) {
        canvas.drawRRect(rect, fill);
      }

      canvas.drawRRect(rect, stroke);
    }

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final mobile = size.width < 768;

    _drawGroup(
      canvas,
      Offset(size.width * 0.02, size.height * 0.08),
      mobile ? 210 : 340,
      -0.24,
      const Color(0xFF8E7FBF),
      3,
    );

    _drawGroup(
      canvas,
      Offset(size.width * 0.94, size.height * 0.13),
      mobile ? 260 : 440,
      0.28,
      const Color(0xFF7AA5D8),
      4,
    );

    _drawGroup(
      canvas,
      Offset(size.width * 0.24, size.height * 1.02),
      mobile ? 230 : 360,
      0.35,
      const Color(0xFFC97B63),
      3,
    );

    if (!mobile) {
      _drawGroup(
        canvas,
        Offset(size.width * 0.99, size.height * 0.94),
        390,
        -0.32,
        const Color(0xFF4A9C82),
        4,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SobrePatternPainter oldDelegate) {
    return false;
  }
}

class _DoctorBackgroundPainter extends CustomPainter {
  const _DoctorBackgroundPainter();

  void _drawSquares(
    Canvas canvas,
    Offset center,
    double side,
    double rotation,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final stroke = Paint()
      ..color = color.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (var i = 0; i < 3; i++) {
      final dimension = side * (1 - i * 0.23);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: dimension,
            height: dimension,
          ),
          Radius.circular(dimension * 0.13),
        ),
        stroke,
      );
    }

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    _drawSquares(
      canvas,
      Offset(size.width * 0.68, size.height * 0.35),
      size.width * 0.95,
      0.25,
      Colors.white,
    );

    _drawSquares(
      canvas,
      Offset(size.width * 0.12, size.height * 0.90),
      size.width * 0.60,
      -0.24,
      const Color(0xFF8CD4B9),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DoctorBackgroundPainter oldDelegate) {
    return false;
  }
}

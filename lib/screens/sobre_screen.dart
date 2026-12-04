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

        precacheImage(const AssetImage('assets/images/MEDICO.png'), context),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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
                  _buildPosTratamentoSection(context),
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

                margin: isMobile
                    ? (isCadastro
                          ? EdgeInsets.zero
                          : EdgeInsets.all(isSmallMobile ? 8 : 12))
                    : const EdgeInsets.all(20),
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.94,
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
    return Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(color: Color(0xFFE8EFF2)),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _SobrePatternPainter()),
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
          _sectionFrame(context, (width) {
            final mobile = width < 850;
            final content = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('PROGRAMA DE APOIO AO TABAGISMO', _blueDark),
                const SizedBox(height: 22),
                Text(
                  'Tratamento e acompanhamento para parar de fumar.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: mobile ? 34 : 52,
                    fontWeight: FontWeight.w600,
                    height: 1.12,
                    letterSpacing: -1.8,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 24),
                _paragraph(
                  'O Desfumo conecta você à equipe de saúde durante o tratamento do tabagismo e oferece recursos para acompanhar sua evolução, participar dos encontros e continuar recebendo apoio após a conclusão da turma.',
                  size: 16,
                ),
                const SizedBox(height: 30),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _button(
                      'Criar minha conta',
                      Icons.arrow_forward_rounded,
                      () => _showAuthModal(context, initialTab: 1),
                    ),
                    _button(
                      'Já tenho conta',
                      Icons.login_outlined,
                      () => _showAuthModal(context),
                      outlined: true,
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                const Divider(color: Color(0xFFCADDEB)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.health_and_safety_outlined,
                      color: _blueDark,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _paragraph(
                        'Acompanhamento em saúde durante e após o tratamento.',
                        size: 13,
                      ),
                    ),
                  ],
                ),
              ],
            );

            if (mobile) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  const SizedBox(height: 28),
                  _doctorVisual(320),
                ],
              );
            }

            return Row(
              children: [
                Expanded(flex: 6, child: content),
                const SizedBox(width: 56),
                Expanded(flex: 5, child: _doctorVisual(480)),
              ],
            );
          }, vertical: 56),
        ],
      ),
    );
  }

  Widget _doctorVisual(double height) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: 35,
            child: Container(
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: _mintBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: const CustomPaint(painter: _SobrePatternPainter()),
            ),
          ),
          Positioned.fill(
            bottom: 12,
            child: Image.asset(
              'assets/images/MEDICO.png',
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
            ),
          ),
          Positioned(
            left: 12,
            bottom: 18,
            right: 12,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _mintBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _iconBox(Icons.medical_services_outlined, _mint, _green),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'Cuidado orientado por profissionais',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSobreSection(BuildContext context) {
    return ColoredBox(
      color: _white,
      child: _sectionFrame(context, (width) {
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('01 / O TRATAMENTO', _green),
            const SizedBox(height: 18),
            _heading('O tabagismo é uma condição que pode ser tratada.', width),
            const SizedBox(height: 20),
            _paragraph(
              'A dependência da nicotina envolve aspectos físicos, emocionais e comportamentais. O acompanhamento em saúde ajuda a compreender esses fatores e a desenvolver estratégias para lidar com a vontade de fumar.',
            ),
          ],
        );

        final details = Column(
          children: [
            _detailRow(
              Icons.groups_outlined,
              'Encontros em grupo',
              'Participe de encontros conduzidos pela equipe de saúde, compartilhe experiências e desenvolva estratégias para parar de fumar.',
              _mint,
              _green,
            ),
            const Divider(height: 32, color: _border),
            _detailRow(
              Icons.medical_services_outlined,
              'Orientação em saúde',
              'Receba orientações da equipe de enfermagem, que acompanha sua evolução e registra as informações dos atendimentos.',
              _blue,
              _blueDark,
            ),
            const Divider(height: 32, color: _border),
            _detailRow(
              Icons.psychology_outlined,
              'Mudança de hábitos',
              'Identifique situações associadas ao cigarro e desenvolva novas formas de lidar com elas.',
              _lavender,
              _lavenderDark,
            ),
          ],
        );

        if (width < 800) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [intro, const SizedBox(height: 32), details],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: intro),
            const SizedBox(width: 80),
            Expanded(child: details),
          ],
        );
      }),
    );
  }

  Widget _buildBeneficiosSection(BuildContext context) {
    return ColoredBox(
      color: _cream,
      child: _sectionFrame(context, (width) {
        final goal = Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF3D6782),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _label('METAS PESSOAIS', Colors.white),
              const SizedBox(height: 28),
              Center(
                child: SizedBox(
                  width: 144,
                  height: 144,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24, width: 1.5),
                        ),
                      ),
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white38),
                        ),
                      ),
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF60839B),
                        ),
                        child: const Icon(
                          Icons.flag_outlined,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Seu progresso em números.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 27,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              _paragraph(
                'Defina sua data de parada e acompanhe o tempo decorrido, o progresso da sua meta e as estimativas de cigarros evitados e economia financeira.',
                color: const Color(0xFFD9EAF5),
              ),
            ],
          ),
        );

        final tools = Column(
          children: [
            _toolTile(
              Icons.assignment_outlined,
              'Teste de Fagerström',
              'Avalie seu nível de dependência da nicotina e consulte o resultado do último teste realizado.',
              _lavender,
              _lavenderDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.monitor_heart_outlined,
              'Diário de sintomas',
              'Registre seus sintomas e acompanhe as mudanças durante e após o tratamento.',
              _terra,
              _terraDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.history_edu_outlined,
              'Meu acompanhamento',
              'Consulte seu histórico assistencial, os registros dos atendimentos e as informações sobre sua participação no programa.',
              _mint,
              _green,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.menu_book_outlined,
              'Materiais de apoio',
              'Acesse informações para entender o tabagismo e lidar com as dificuldades de parar de fumar.',
              _blue,
              _blueDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.notifications_outlined,
              'Notificações',
              'Receba informações sobre matrículas, encontros, agendamentos e atualizações do seu acompanhamento.',
              _mint,
              _green,
            ),
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('02 / RECURSOS DIGITAIS', _blueDark),
            const SizedBox(height: 18),
            _heading('Ferramentas para acompanhar sua evolução.', width),
            const SizedBox(height: 14),
            _paragraph(
              'Consulte suas informações, acompanhe suas metas e utilize os recursos disponíveis em cada etapa do acompanhamento.',
            ),
            const SizedBox(height: 32),
            if (width < 800) ...[
              goal,
              const SizedBox(height: 12),
              tools,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: goal),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: tools),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildProgramaInfoSection(BuildContext context) {
    return ColoredBox(
      color: _white,
      child: _sectionFrame(context, (width) {
        final steps = [
          _step(
            '01',
            Icons.person_add_alt_1_outlined,
            'Crie sua conta',
            'Realize seu cadastro para acessar os recursos da plataforma e solicitar sua participação no programa.',
          ),
          _step(
            '02',
            Icons.location_on_outlined,
            'Escolha uma unidade',
            'Consulte as unidades participantes, os horários e as vagas disponíveis nas turmas.',
          ),
          _step(
            '03',
            Icons.calendar_month_outlined,
            'Solicite sua matrícula',
            'Solicite sua participação em uma turma, acompanhe a situação da matrícula e consulte o cronograma após a confirmação.',
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('03 / COMO PARTICIPAR', _green),
            const SizedBox(height: 18),
            _heading('Como ingressar no programa.', width),
            const SizedBox(height: 32),
            if (width < 800)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final step in steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: step,
                    ),
                ],
              )
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      if (i > 0) const SizedBox(width: 20),
                      Expanded(child: steps[i]),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: _blueDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _paragraph(
                      'A plataforma complementa o acompanhamento profissional e não substitui a avaliação da equipe de saúde.',
                      size: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildPosTratamentoSection(BuildContext context) {
    return ColoredBox(
      color: _cream,
      child: _sectionFrame(context, (width) {
        final intro = Container(
          padding: EdgeInsets.all(width < 600 ? 22 : 32),
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _mintBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _iconBox(Icons.health_and_safety_outlined, _white, _green),
              const SizedBox(height: 24),
              _label('CONTINUIDADE DO CUIDADO', _green),
              const SizedBox(height: 14),
              _heading('O acompanhamento continua após os encontros.', width),
              const SizedBox(height: 18),
              _paragraph(
                'Após a conclusão da turma, o paciente pode ingressar no pós-tratamento e continuar sendo acompanhado pela equipe de enfermagem da unidade de saúde.',
              ),
              const SizedBox(height: 16),
              _paragraph(
                'Essa etapa permite acompanhar a manutenção dos resultados, identificar dificuldades e receber orientações para lidar com possíveis recaídas.',
              ),
              const SizedBox(height: 24),
              const Divider(color: _mintBorder),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: _green, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _paragraph(
                      'A conclusão dos encontros em grupo não significa necessariamente o encerramento do acompanhamento assistencial.',
                      size: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final details = Column(
          children: [
            _toolTile(
              Icons.calendar_month_outlined,
              'Agendamentos',
              'Consulte os atendimentos individuais agendados pela equipe de enfermagem e acompanhe suas datas e horários.',
              _blue,
              _blueDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.medical_services_outlined,
              'Novos atendimentos',
              'Solicite um novo atendimento quando precisar de orientações ou apoio durante o pós-tratamento.',
              _mint,
              _green,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.fact_check_outlined,
              'Minhas solicitações',
              'Acompanhe a situação das solicitações enviadas e consulte as respostas da equipe responsável.',
              _lavender,
              _lavenderDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.assignment_turned_in_outlined,
              'Encerramento do acompanhamento',
              'Solicite o encerramento do pós-tratamento para avaliação da equipe de enfermagem. Seu histórico permanece disponível.',
              _terra,
              _terraDark,
            ),
            const SizedBox(height: 12),
            _toolTile(
              Icons.restart_alt_rounded,
              'Reabertura do acompanhamento',
              'Caso seu acompanhamento tenha sido encerrado ou interrompido após o início do pós-tratamento, solicite sua retomada para avaliação da equipe, desde que não possua outra matrícula ou acompanhamento ativo.',
              _blue,
              _blueDark,
            ),
          ],
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('04 / PÓS-TRATAMENTO', _green),
            const SizedBox(height: 18),
            _heading('Acompanhamento após o tratamento.', width),
            const SizedBox(height: 14),
            _paragraph(
              'Conheça os recursos disponíveis após a conclusão dos encontros e saiba como manter o vínculo com a equipe de saúde.',
            ),
            const SizedBox(height: 32),
            if (width < 800) ...[
              intro,
              const SizedBox(height: 16),
              details,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: intro),
                    const SizedBox(width: 20),
                    Expanded(flex: 6, child: details),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildFinalSection(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFE8EFF2),
      child: _sectionFrame(context, (width) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading('Participe do programa Desfumo.', width),
            const SizedBox(height: 12),
            _paragraph(
              'Crie sua conta para consultar as unidades de saúde, solicitar sua matrícula e acompanhar todas as etapas do tratamento.',
            ),
          ],
        );

        final button = _button(
          'Criar minha conta',
          Icons.arrow_forward_rounded,
          () => _showAuthModal(context, initialTab: 1),
        );

        if (width < 800) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [content, const SizedBox(height: 24), button],
          );
        }

        return Row(
          children: [
            Expanded(child: content),
            const SizedBox(width: 40),
            button,
          ],
        );
      }, vertical: 44),
    );
  }

  Widget _sectionFrame(
    BuildContext context,
    Widget Function(double width) builder, {
    double vertical = 72,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = width < 768 ? 16.0 : (width < 1200 ? 32.0 : 50.0);

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: padding,
          vertical: width < 768 ? vertical * 0.65 : vertical,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1420),
            child: LayoutBuilder(
              builder: (context, constraints) => builder(constraints.maxWidth),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: color,
      ),
    );
  }

  Widget _heading(String text, double width) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: width < 600 ? 27 : 38,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.1,
        height: 1.18,
        color: _ink,
      ),
    );
  }

  Widget _paragraph(String text, {double size = 14, Color color = _body}) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        height: 1.75,
        color: color,
      ),
    );
  }

  Widget _iconBox(IconData icon, Color background, Color accent) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: accent, size: 24),
    );
  }

  Widget _detailRow(
    IconData icon,
    String title,
    String description,
    Color background,
    Color accent,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconBox(icon, background, accent),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              _paragraph(description, size: 13),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toolTile(
    IconData icon,
    String title,
    String description,
    Color background,
    Color accent,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: _detailRow(
        icon,
        title,
        description,
        Colors.white.withValues(alpha: 0.55),
        accent,
      ),
    );
  }

  Widget _step(String number, IconData icon, String title, String description) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBox(icon, _mint, _green),
              const Spacer(),
              Text(
                number,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: _green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 10),
          _paragraph(description, size: 13),
        ],
      ),
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool outlined = false,
  }) {
    const textStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    const padding = EdgeInsets.symmetric(horizontal: 22, vertical: 20);

    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: _blueDark,
          side: const BorderSide(color: Color(0xFF9CB7CA)),
          padding: padding,
          shape: shape,
          textStyle: textStyle,
        ),
      );
    }

    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: _blueDark,
        foregroundColor: Colors.white,
        padding: padding,
        shape: shape,
        textStyle: textStyle,
      ),
    );
  }
}

class _SobrePatternPainter extends CustomPainter {
  const _SobrePatternPainter();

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

    final scale = size.width < 768 ? 0.78 : 1.0;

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
  bool shouldRepaint(covariant _SobrePatternPainter oldDelegate) => false;
}

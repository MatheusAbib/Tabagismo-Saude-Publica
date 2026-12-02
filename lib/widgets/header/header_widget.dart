import 'package:tabagismo_app/screens/pos_tratamento_screen.dart';
import 'package:tabagismo_app/widgets/header/modals/meu_acompanhamento_modal.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';
import 'package:tabagismo_app/services/polling_service.dart';
import 'package:tabagismo_app/widgets/header/header_actions_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/logout_modal_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/meus_dados_modal.dart';
import 'package:tabagismo_app/widgets/header/modals/fagerstrom_modal_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/notificacoes_modal.dart';
import 'package:tabagismo_app/widgets/header/modals/sintomas_modal_widget.dart';
import 'package:tabagismo_app/screens/upa_screen.dart';
import 'package:tabagismo_app/screens/matriculas_screen.dart';

class HeaderWidget extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Map<String, dynamic> userData;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool isHome;
  final Function(String)? onNameUpdated;

  const HeaderWidget({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.icon,
    this.iconColor = Colors.white,
    required this.userData,
    this.showBackButton = false,
    this.onBackPressed,
    this.isHome = false,
    this.onNameUpdated,
  });

  @override
  State<HeaderWidget> createState() => _HeaderWidgetState();
}

class _HeaderWidgetState extends State<HeaderWidget> {
  static const Color _background = Color(0xFFFFFDF9);
  static const Color _foreground = Color(0xFF333333);
  static const Color _secondary = Color(0xFF667078);
  static const Color _primary = Color(0xFF426E8C);
  static const Color _softBlue = Color(0xFFE1EDF6);
  static const Color _border = Color(0xFFDEDCD5);
  static const Color _divider = Color(0xFFE6E5DF);
  static const Color _warning = Color(0xFF986B29);
  static const Color _warningBackground = Color(0xFFFFF1D8);

  final AuthService _authService = AuthService();

  Map<String, dynamic>? _perfil;
  int _naoLidas = 0;
  int _requestId = 0;

  Map<String, dynamic> get _dados => {...widget.userData, ...?_perfil};

  @override
  void initState() {
    super.initState();
    MeusDadosModal.revisaoPerfil.addListener(_perfilAlterado);
    _atualizarPerfil();
  }

  @override
  void didUpdateWidget(covariant HeaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.userData['id'] != widget.userData['id']) {
      _perfil = null;
      _atualizarPerfil();
    }
  }

  void _perfilAlterado() {
    if (mounted) {
      _atualizarPerfil();
    }
  }

  @override
  void dispose() {
    MeusDadosModal.revisaoPerfil.removeListener(_perfilAlterado);
    super.dispose();
  }

  Future<void> _atualizarPerfil() async {
    final requestId = ++_requestId;

    try {
      final response = await _authService.getUserData();
      final user = response['user'];

      if (!mounted || requestId != _requestId || user is! Map) {
        return;
      }

      setState(() {
        _perfil = Map<String, dynamic>.from(user);
      });
    } catch (_) {}
  }

  Future<void> _abrirPerfil() async {
    await MeusDadosModal.show(context);

    if (!mounted) return;

    await _atualizarPerfil();

    if (!mounted) return;

    final nome = _perfil?['nomeCompleto']?.toString().trim();

    if (nome != null && nome.isNotEmpty) {
      widget.onNameUpdated?.call(nome);
    }
  }

  bool get _usuarioComum {
    final tipo = _dados['tipo_usuario'] ?? _dados['tipoUsuario'] ?? 'comum';

    final admin = _dados['is_admin'];

    return tipo == 'comum' && admin != true && admin != 1 && admin != '1';
  }

  int get _pendencias {
    if (!_usuarioComum || _perfil == null) return 0;

    final sexo = _dados['sexo']?.toString().trim() ?? '';

    final telefone = (_dados['telefone']?.toString() ?? '').replaceAll(
      RegExp(r'[^\d]'),
      '',
    );

    final nascimento = DateTime.tryParse(
      _dados['dataNascimento']?.toString() ?? '',
    );

    return [
      sexo.isEmpty,
      nascimento == null ||
          nascimento.year < 1900 ||
          nascimento.isAfter(DateTime.now()),
      telefone.length != 11,
    ].where((item) => item).length;
  }

  String get _nomeCompleto {
    final nome = (_dados['nomeCompleto'] ?? _dados['nome'] ?? 'Usuário')
        .toString()
        .trim();

    return nome.isEmpty ? 'Usuário' : nome;
  }

  String get _firstName {
    return _nomeCompleto.split(RegExp(r'\s+')).first;
  }

  String get _iniciais {
    final partes = _nomeCompleto
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList();

    if (partes.isEmpty) return 'U';

    if (partes.length == 1) {
      return partes.first[0].toUpperCase();
    }

    return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
  }

  Future<void> _showNotificationsDialog() async {
    final destino = await NotificacoesModal.show(context);

    if (!mounted || destino == null) return;

    if (destino == 'atendimentos') {
      await MeuAcompanhamentoModal.show(context);
      return;
    }

    if (destino == 'pos_tratamento') {
      try {
        final resposta = await AuthService().verificarMatriculaAtiva();

        if (!mounted) return;

        if (resposta['hasPostTreatment'] == true) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PosTratamentoScreen(
                userData: _dados,
                onNameUpdated: widget.onNameUpdated,
              ),
            ),
          );
          return;
        }
      } catch (_) {
        if (!mounted) return;

        ToastService.showError(
          context,
          'Não foi possível consultar sua situação assistencial.',
        );
        return;
      }
    }

    if (destino == 'matriculas' || destino == 'pos_tratamento') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MyEnrollmentsScreen(
            userData: _dados,
            onNameUpdated: widget.onNameUpdated,
          ),
        ),
      );
    }
  }

  Future<void> _openUPAScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            UPAScreen(userData: _dados, onNameUpdated: widget.onNameUpdated),
      ),
    );

    if (mounted) {
      await _atualizarPerfil();
    }
  }

  Future<void> _openMyEnrollments() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MyEnrollmentsScreen(
          userData: _dados,
          onNameUpdated: widget.onNameUpdated,
        ),
      ),
    );

    if (mounted) {
      await _atualizarPerfil();
    }
  }

  void _openFagerstromTest() {
    FagerstromTestModal.show(
      context,
      onScoreUpdated: (score) {
        if (!mounted) return;

        ToastService.showSuccess(
          context,
          'Teste de Fagerström finalizado! Score: $score',
        );
      },
    );
  }

  void _showSintomasModal() {
    SintomasModalWidget.show(context);
  }

  void _handleMenuSelection(String value) {
    switch (value) {
      case 'turmas_apoio':
        _openUPAScreen();
        break;
      case 'sintomas':
        _showSintomasModal();
        break;
      case 'teste_fagerstrom':
        _openFagerstromTest();
        break;
      case 'meu_acompanhamento':
        MeuAcompanhamentoModal.show(context);
        break;
      case 'minhas_matriculas':
        _openMyEnrollments();
        break;
      case 'editar_dados':
        _abrirPerfil();
        break;
      case 'sair':
        LogoutModal.show(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1200;

    final horizontalPadding = isMobile ? 12.0 : (isTablet ? 24.0 : 50.0);

    return Consumer<PollingService>(
      builder: (context, pollingService, child) {
        _naoLidas = pollingService.notificacoesNaoLidas;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          decoration: const BoxDecoration(
            color: _background,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_pendencias > 0)
                _buildProfileBanner(isMobile, horizontalPadding),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: isMobile ? 10 : 14,
                ),
                child: widget.isHome
                    ? _buildHomeHeader(isMobile)
                    : _buildSecondaryHeader(isMobile),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileBanner(bool isMobile, double horizontalPadding) {
    final mensagem = _pendencias == 1
        ? 'Você possui 1 dado pendente.'
        : 'Você possui $_pendencias dados pendentes.';

    final action = TextButton(
      onPressed: _abrirPerfil,
      style: TextButton.styleFrom(
        foregroundColor: _warning,
        backgroundColor: const Color(0xFFF8E6C5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        minimumSize: const Size(0, 34),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Completar perfil',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(width: 7),
          Icon(Icons.arrow_forward_rounded, size: 15),
        ],
      ),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 9),
      decoration: const BoxDecoration(
        color: _warningBackground,
        border: Border(bottom: BorderSide(color: Color(0xFFE8D4AC))),
      ),
      child: Row(
        crossAxisAlignment: isMobile
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.info_outline_rounded, color: _warning, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Seu perfil está incompleto',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: _warning,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  mensagem,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    color: _warning,
                    fontSize: 11,
                  ),
                ),
                if (isMobile) ...[const SizedBox(height: 8), action],
              ],
            ),
          ),
          if (!isMobile) ...[const SizedBox(width: 16), action],
        ],
      ),
    );
  }

  Widget _buildHomeHeader(bool isMobile) {
    return Row(
      children: [
        if (widget.showBackButton) ...[
          _buildBackButton(),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildLogo(isMobile),
          ),
        ),
        const SizedBox(width: 12),
        if (!isMobile) ...[
          _buildSupportGroupsButton(),
          const SizedBox(width: 18),
        ],
        _buildNotificationBell(isMobile),
        SizedBox(width: isMobile ? 8 : 14),
        Container(width: 1, height: isMobile ? 28 : 36, color: _divider),
        SizedBox(width: isMobile ? 8 : 14),
        _buildPopupMenu(isMobile: isMobile, includeSupportGroups: isMobile),
      ],
    );
  }

  Widget _buildLogo(bool isMobile) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isMobile ? 37 : 48,
              height: isMobile ? 37 : 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _primary,
                borderRadius: BorderRadius.circular(isMobile ? 10 : 13),
              ),
              child: Icon(
                widget.icon,
                color: Colors.white,
                size: isMobile ? 22 : 28,
              ),
            ),
            SizedBox(width: isMobile ? 8 : 12),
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
                      fontSize: isMobile ? 23 : 31,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.7,
                      color: _foreground,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Apoio ao Tabagismo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _secondary,
                      fontSize: isMobile ? 9 : 11,
                      fontFamily: 'Inter',
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onBackPressed ?? () => Navigator.pop(context),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: _foreground,
            size: 19,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationBell(bool isMobile) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tooltip(
          message: 'Notificações',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _showNotificationsDialog,
              borderRadius: BorderRadius.circular(10),
              hoverColor: _softBlue,
              child: SizedBox(
                width: isMobile ? 32 : 42,
                height: isMobile ? 36 : 42,
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: _primary,
                  size: isMobile ? 23 : 25,
                ),
              ),
            ),
          ),
        ),
        if (_naoLidas > 0)
          Positioned(
            right: -2,
            top: -2,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFC76D60),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _background, width: 2),
                ),
                child: Text(
                  _naoLidas > 9 ? '9+' : '$_naoLidas',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSupportGroupsButton() {
    return Material(
      color: _primary,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: _openUPAScreen,
        borderRadius: BorderRadius.circular(9),
        hoverColor: Colors.white.withOpacity(0.10),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_outlined, color: Colors.white, size: 19),
              SizedBox(width: 8),
              Text(
                'Turmas de Apoio',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(bool isMobile) {
    final size = isMobile ? 34.0 : 40.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _softBlue,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFCADDEB)),
          ),
          child: Text(
            _iniciais,
            style: TextStyle(
              fontFamily: 'Inter',
              color: _primary,
              fontSize: isMobile ? 12 : 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (_pendencias > 0)
          Positioned(
            right: -3,
            top: -3,
            child: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: const Color(0xFFC4974D),
                shape: BoxShape.circle,
                border: Border.all(color: _background, width: 2),
              ),
              child: const Icon(
                Icons.priority_high_rounded,
                color: Colors.white,
                size: 11,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPopupMenu({
    required bool isMobile,
    required bool includeSupportGroups,
  }) {
    return PopupMenuButton<String>(
      tooltip: 'Minha conta',
      offset: Offset(0, isMobile ? 45 : 55),
      elevation: 0,
      color: _background,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(minWidth: 230, maxWidth: 280),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: _border),
      ),
      onSelected: _handleMenuSelection,
      itemBuilder: (context) =>
          _buildMenuItems(includeSupportGroups: includeSupportGroups),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAvatar(isMobile),
            if (!isMobile) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 105),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _firstName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Minha conta',
                      style: TextStyle(
                        color: _secondary,
                        fontSize: 11,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
            ] else
              const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _secondary,
              size: isMobile ? 16 : 19,
            ),
          ],
        ),
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildMenuItems({
    required bool includeSupportGroups,
  }) {
    return [
      PopupMenuItem<String>(
        enabled: false,
        height: 60,
        child: Row(
          children: [
            _buildAvatar(false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _nomeCompleto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _foreground,
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _pendencias > 0 ? 'Perfil incompleto' : 'Minha conta',
                    style: TextStyle(
                      color: _pendencias > 0 ? _warning : _secondary,
                      fontFamily: 'Inter',
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const PopupMenuDivider(height: 10),
      if (includeSupportGroups) ...[
        _buildMenuItem(
          value: 'turmas_apoio',
          icon: Icons.location_on_outlined,
          label: 'Turmas de Apoio',
        ),
        const PopupMenuDivider(height: 8),
      ],
      _buildMenuItem(
        value: 'sintomas',
        icon: Icons.monitor_heart_outlined,
        label: 'Sintomas Diários',
      ),
      _buildMenuItem(
        value: 'teste_fagerstrom',
        icon: Icons.assessment_outlined,
        label: 'Teste de Fagerström',
      ),
      _buildMenuItem(
        value: 'minhas_matriculas',
        icon: Icons.list_alt_outlined,
        label: 'Minhas Matrículas',
      ),
      _buildMenuItem(
        value: 'meu_acompanhamento',
        icon: Icons.history_edu_outlined,
        label: 'Meus atendimentos',
      ),
      const PopupMenuDivider(height: 10),
      _buildMenuItem(
        value: 'editar_dados',
        icon: Icons.person_outline_rounded,
        label: 'Meus Dados',
      ),
      _buildMenuItem(
        value: 'sair',
        icon: Icons.logout_rounded,
        label: 'Sair',
        isDestructive: true,
      ),
    ];
  }

  PopupMenuItem<String> _buildMenuItem({
    required String value,
    required IconData icon,
    required String label,
    bool isDestructive = false,
  }) {
    final itemColor = isDestructive
        ? const Color(0xFFB85F55)
        : switch (value) {
            'sintomas' => const Color(0xFF8F4A2C),
            'teste_fagerstrom' => const Color(0xFF65568D),
            'minhas_matriculas' => const Color(0xFF426E8C),
            'meu_acompanhamento' => const Color(0xFF2F7A63),
            'editar_dados' => const Color(0xFF94702E),
            _ => _primary,
          };

    final iconBackground = isDestructive
        ? const Color(0xFFF5DEDC)
        : switch (value) {
            'sintomas' => const Color(0xFFF2D9CC),
            'teste_fagerstrom' => const Color(0xFFE8E5F4),
            'minhas_matriculas' => const Color(0xFFE1EDF6),
            'meu_acompanhamento' => const Color(0xFFD9F0E6),
            'editar_dados' => const Color(0xFFF5E8CB),
            _ => const Color(0xFFE1EDF6),
          };

    return PopupMenuItem<String>(
      value: value,
      height: 50,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: itemColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isDestructive ? itemColor : _foreground,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                fontFamily: 'Inter',
              ),
            ),
          ),
          if (value == 'editar_dados' && _pendencias > 0)
            const Icon(Icons.warning_amber_rounded, color: _warning, size: 18),
        ],
      ),
    );
  }

  Widget _buildSecondaryHeader(bool isMobile) {
    return Row(
      children: [
        if (widget.showBackButton) ...[
          _buildBackButton(),
          const SizedBox(width: 10),
        ],
        Container(
          width: isMobile ? 38 : 46,
          height: isMobile ? 38 : 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            widget.icon,
            color: Colors.white,
            size: isMobile ? 23 : 27,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isMobile ? widget.title.split(' • ').first : widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _foreground,
                  fontSize: isMobile ? 16 : 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  fontFamily: 'Inter',
                ),
              ),
              if (!isMobile && widget.subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _secondary,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (_usuarioComum) ...[
          _buildNotificationBell(isMobile),
          const SizedBox(width: 12),
          _buildPopupMenu(isMobile: isMobile, includeSupportGroups: true),
        ] else
          HeaderActionsWidget(
            userData: _dados,
            onEditData: _abrirPerfil,
            onChangePassword: _abrirPerfil,
          ),
      ],
    );
  }
}

import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/notification_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';

class NotificacoesModal {
  static Future<String?> show(BuildContext context) {
    return showBlurDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) => const _NotificacoesModalContent(),
    );
  }
}

class _NotificacoesModalContent extends StatefulWidget {
  const _NotificacoesModalContent();

  @override
  State<_NotificacoesModalContent> createState() =>
      _NotificacoesModalContentState();
}

class _NotificacoesModalContentState extends State<_NotificacoesModalContent> {
  static const Color _background = Color(0xFFFFFDF9);
  static const Color _surface = Color(0xFFFFFDF9);
  static const Color _foreground = Color(0xFF333333);
  static const Color _secondary = Color(0xFF667078);
  static const Color _primary = Color(0xFF426E8C);
  static const Color _softBlue = Color(0xFFE1EDF6);
  static const Color _border = Color(0xFFE6E5DF);
  static const Color _danger = Color(0xFFC65D47);
  static const Color _dangerSoft = Color(0xFFF9EBE7);

  List<Map<String, dynamic>> _notificacoes = [];

  bool _isLoading = true;
  bool _isProcessing = false;
  bool _somenteNaoLidas = false;

  int get _naoLidas {
    return _notificacoes.where((notif) => !_estaLida(notif)).length;
  }

  bool _estaLida(Map<String, dynamic> notif) {
    final valor = notif['lida'];
    return valor == true || valor == 1 || valor == '1';
  }

  @override
  void initState() {
    super.initState();
    _carregarNotificacoes();
  }

  Future<void> _carregarNotificacoes() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await NotificationService.getNotificacoes();

      if (!mounted) return;

      setState(() {
        _notificacoes = List<Map<String, dynamic>>.from(
          response['notificacoes'] ?? [],
        );
      });
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, 'Erro ao carregar notificações: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _marcarTodasComoLidas() async {
    if (_isProcessing || _naoLidas == 0) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await NotificationService.marcarTodasComoLidas();

      if (!mounted) return;

      setState(() {
        _notificacoes = _notificacoes.map((notif) {
          return {...notif, 'lida': 1};
        }).toList();
      });

      ToastService.showSuccess(
        context,
        'Todas as notificações foram marcadas como lidas.',
      );
    } catch (e) {
      if (mounted) {
        ToastService.showError(
          context,
          'Não foi possível marcar as notificações como lidas.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  String? _destinoNotificacao(Map<String, dynamic> notif) {
    final titulo = notif['titulo']?.toString().trim() ?? '';

    switch (titulo) {
      case 'Início do pós-tratamento':
      case 'Pós-tratamento iniciado':
        return 'pos_tratamento';

      case 'Novo atendimento registrado':
      case 'Atendimento atualizado':
        return 'atendimentos';

      case 'Turma concluída':
      case 'Turma cancelada':
      case 'Acompanhamento encerrado':
      case 'Acompanhamento interrompido':
        return 'matriculas';
    }

    switch (notif['acao_url']) {
      case '/my-enrollments':
        return 'matriculas';
      case '/pos-tratamento':
        return 'pos_tratamento';
      case '/meus-atendimentos':
        return 'atendimentos';
    }

    return null;
  }

  Future<void> _abrirNotificacao(Map<String, dynamic> notif) async {
    if (_isProcessing) return;

    final id = int.tryParse('${notif['id']}');
    final destino = _destinoNotificacao(notif);

    if (!_estaLida(notif) && id != null) {
      await _marcarComoLida(id);
    }

    if (!mounted || destino == null) return;

    Navigator.of(context).pop(destino);
  }

  Future<void> _marcarComoLida(int id) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await NotificationService.marcarComoLida(id);

      if (!mounted) return;

      setState(() {
        _notificacoes = _notificacoes.map((notif) {
          if (notif['id']?.toString() == id.toString()) {
            return {...notif, 'lida': 1};
          }

          return notif;
        }).toList();
      });
    } catch (e) {
      if (mounted) {
        ToastService.showError(
          context,
          'Não foi possível marcar a notificação como lida.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _limparNotificacoes() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await NotificationService.limparTodas();

      if (!mounted) return;

      setState(() {
        _notificacoes = [];
        _somenteNaoLidas = false;
      });

      ToastService.showSuccess(
        context,
        'Todas as notificações foram removidas.',
      );
    } catch (e) {
      if (mounted) {
        ToastService.showError(
          context,
          'Não foi possível limpar as notificações.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _confirmarLimparNotificacoes() {
    showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final isSmallMobile = MediaQuery.sizeOf(dialogContext).width < 400;

        return Dialog(
          backgroundColor: const Color(0xFFFFFDF9),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(
            horizontal: isSmallMobile ? 12 : 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _border),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: MediaQuery.sizeOf(dialogContext).height - 48,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isSmallMobile ? 20 : 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _dangerSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: _danger,
                      size: 31,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Limpar notificações?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: _foreground,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 11),
                  const Text(
                    'Todas as notificações serão removidas do seu histórico. Esta ação não poderá ser desfeita.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: _secondary,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: _outlineButtonStyle(),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _limparNotificacoes();
                          },
                          icon: const Icon(Icons.delete_outline, size: 17),
                          label: const Text('Limpar'),
                          style: _dangerButtonStyle(),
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
  }

  String _formatarDataHora(String? dataStr) {
    if (dataStr == null || dataStr.isEmpty) return '';

    try {
      final date = DateTime.parse(dataStr).toLocal();
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.isNegative) {
        return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      }

      if (diff.inDays >= 1) {
        if (diff.inDays == 1) return 'Ontem';

        return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      }

      if (diff.inHours >= 1) {
        return 'Há ${diff.inHours}h';
      }

      if (diff.inMinutes >= 1) {
        return 'Há ${diff.inMinutes}min';
      }

      return 'Agora mesmo';
    } catch (e) {
      return '';
    }
  }

  IconData _getTipoIcon(String tipo) {
    switch (tipo) {
      case 'matricula':
        return Icons.school_outlined;
      case 'sintoma':
        return Icons.monitor_heart_outlined;
      case 'fagerstrom':
        return Icons.assignment_outlined;
      case 'sucesso':
        return Icons.check_circle_outline;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  String _getTipoLabel(String tipo) {
    switch (tipo) {
      case 'matricula':
        return 'Matrícula';
      case 'sintoma':
        return 'Acompanhamento';
      case 'fagerstrom':
        return 'Teste de Fagerström';
      case 'sucesso':
        return 'Atualização';
      default:
        return 'Notificação';
    }
  }

  ButtonStyle _outlineButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: _secondary,
      side: const BorderSide(color: _border),
      elevation: 0,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    );
  }

  ButtonStyle _dangerButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: _danger,
      foregroundColor: Colors.white,
      elevation: 0,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 600;
    final isSmallMobile = size.width < 400;

    return Dialog(
      backgroundColor: const Color(0xFFFFFDF9),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isSmallMobile ? 8 : (isMobile ? 12 : 24),
        vertical: isMobile ? 12 : 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: size.height - (isMobile ? 24 : 48),
        ),
        child: SizedBox(
          height:
              size.height *
              (_isLoading || _notificacoes.isNotEmpty
                  ? (isMobile ? 0.86 : 0.75)
                  : (isMobile ? 0.76 : 0.64)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Column(
              children: [
                _buildHeader(isMobile),
                const Divider(height: 1, thickness: 1, color: _border),
                if (!_isLoading && _notificacoes.isNotEmpty)
                  _buildToolbar(isMobile),
                Expanded(
                  child: _isLoading
                      ? _buildLoading()
                      : _notificacoes.isEmpty
                      ? _buildEmptyState()
                      : _buildNotificationList(isMobile),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 22,
        vertical: 18,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _softBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: _primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notificações',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                    color: _foreground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isLoading
                      ? 'Carregando notificações'
                      : _naoLidas == 0
                      ? 'Nenhuma notificação não lida'
                      : '$_naoLidas ${_naoLidas == 1 ? 'notificação não lida' : 'notificações não lidas'}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.4,
                    color: _secondary,
                  ),
                ),
              ],
            ),
          ),
          if (!_isLoading && _notificacoes.isNotEmpty)
            PopupMenuButton<String>(
              enabled: !_isProcessing,
              tooltip: 'Mais opções',
              icon: const Icon(
                Icons.more_vert_rounded,
                color: _secondary,
                size: 22,
              ),
              padding: EdgeInsets.zero,
              color: _surface,
              surfaceTintColor: Colors.transparent,
              elevation: 1,
              position: PopupMenuPosition.under,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: _border),
              ),
              onSelected: (value) {
                if (value == 'read') {
                  _marcarTodasComoLidas();
                } else if (value == 'clear') {
                  _confirmarLimparNotificacoes();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  value: 'read',
                  enabled: _naoLidas > 0,
                  child: Row(
                    children: [
                      Icon(
                        Icons.done_all_rounded,
                        size: 19,
                        color: _naoLidas > 0
                            ? _primary
                            : _secondary.withValues(alpha: 0.45),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Marcar todas como lidas',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: _naoLidas > 0
                              ? _foreground
                              : _secondary.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        color: _danger,
                        size: 19,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Limpar notificações',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: _danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          IconButton(
            tooltip: 'Fechar',
            onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: _secondary, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(bool isMobile) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 22,
        14,
        isMobile ? 16 : 22,
        8,
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F1F0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildFilter(
                label: 'Todas',
                count: _notificacoes.length,
                selected: !_somenteNaoLidas,
                onTap: () {
                  setState(() => _somenteNaoLidas = false);
                },
              ),
            ),
            Expanded(
              child: _buildFilter(
                label: 'Não lidas',
                count: _naoLidas,
                selected: _somenteNaoLidas,
                onTap: () {
                  setState(() => _somenteNaoLidas = true);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilter({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? _surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: selected ? _border : Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? _primary : _secondary,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '$count',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? _primary : _secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(color: _primary, strokeWidth: 2.5),
    );
  }

  Widget _buildEmptyState({bool somenteNaoLidas = false}) {
    final accent = somenteNaoLidas ? const Color(0xFF2F7A63) : _primary;

    final soft = somenteNaoLidas ? const Color(0xFFD9F0E6) : _softBlue;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 16 : 24),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 18 : 32,
                vertical: compact ? 30 : 44,
              ),
              decoration: BoxDecoration(
                color: Color.alphaBlend(soft.withValues(alpha: 0.32), _surface),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: accent.withValues(alpha: 0.13)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 144,
                    height: 144,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 144,
                          height: 144,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: soft.withValues(alpha: 0.45),
                          ),
                        ),
                        Container(
                          width: 116,
                          height: 116,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: soft,
                          ),
                        ),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.12),
                          ),
                          child: Icon(
                            somenteNaoLidas
                                ? Icons.notifications_active_outlined
                                : Icons.notifications_none_rounded,
                            color: accent,
                            size: 34,
                          ),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: _surface, width: 3),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'CENTRAL DE NOTIFICAÇÕES',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    somenteNaoLidas
                        ? 'Tudo em dia'
                        : 'Nenhuma notificação por enquanto',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: compact ? 20 : 23,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      height: 1.3,
                      color: _foreground,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      somenteNaoLidas
                          ? 'Você já leu todas as suas notificações. Consulte o histórico para rever os avisos anteriores.'
                          : 'Os avisos sobre suas metas, matrículas e atividades aparecerão aqui.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        height: 1.7,
                        color: _secondary,
                      ),
                    ),
                  ),
                  if (somenteNaoLidas) ...[
                    const SizedBox(height: 22),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _somenteNaoLidas = false);
                      },
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Ver todas as notificações'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        backgroundColor: _surface,
                        side: BorderSide(color: accent.withValues(alpha: 0.25)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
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
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _getDateGroup(Map<String, dynamic> notif) {
    final date = DateTime.tryParse(
      notif['data_criacao']?.toString() ?? '',
    )?.toLocal();

    if (date == null) return 'Anteriores';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final notificationDay = DateTime(date.year, date.month, date.day);

    if (notificationDay == today) return 'Hoje';
    if (notificationDay == yesterday) return 'Ontem';

    return 'Anteriores';
  }

  Color _getNotificationColor(String tipo) {
    switch (tipo) {
      case 'sucesso':
        return const Color(0xFF2F7A63);
      case 'fagerstrom':
        return const Color(0xFF75649C);
      case 'sintoma':
        return const Color(0xFFB86B47);
      case 'matricula':
        return _primary;
      case 'alerta':
        return _danger;
      default:
        return _primary;
    }
  }

  Color _getNotificationBackground(String tipo) {
    switch (tipo) {
      case 'sucesso':
        return const Color(0xFFD9F0E6);
      case 'fagerstrom':
        return const Color(0xFFECE5F5);
      case 'sintoma':
        return const Color(0xFFF2E2D7);
      case 'matricula':
        return _softBlue;
      case 'alerta':
        return _dangerSoft;
      default:
        return _softBlue;
    }
  }

  Widget _buildNotificationList(bool isMobile) {
    final notifications = _somenteNaoLidas
        ? _notificacoes.where((notif) => !_estaLida(notif)).toList()
        : List<Map<String, dynamic>>.from(_notificacoes);

    if (notifications.isEmpty) {
      return _buildEmptyState(somenteNaoLidas: true);
    }

    final groups = <String, List<Map<String, dynamic>>>{
      'Hoje': [],
      'Ontem': [],
      'Anteriores': [],
    };

    for (final notification in notifications) {
      groups[_getDateGroup(notification)]!.add(notification);
    }

    final children = <Widget>[];

    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;

      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Row(
            children: [
              Text(
                entry.key.toUpperCase(),
                style: const TextStyle(
                  color: _secondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Divider(color: _border, height: 1)),
            ],
          ),
        ),
      );

      for (final notification in entry.value) {
        children.add(
          Padding(
            key: ValueKey(notification['id']),
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildNotificationItem(notification),
          ),
        );
      }
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 20,
        10,
        isMobile ? 12 : 20,
        16,
      ),
      children: children,
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> notif) {
    final isLida = _estaLida(notif);
    final tipo = notif['tipo']?.toString() ?? '';
    final titulo = notif['titulo']?.toString() ?? 'Notificação';
    final mensagem = notif['mensagem']?.toString() ?? '';
    final dataHora = _formatarDataHora(notif['data_criacao']?.toString());

    final id = int.tryParse(notif['id']?.toString() ?? '');
    final color = _getNotificationColor(tipo);
    final background = _getNotificationBackground(tipo);
    final canRead = !isLida && id != null && !_isProcessing;

    IconData icon = _getTipoIcon(tipo);

    if (titulo.toLowerCase().contains('login')) {
      icon = Icons.login_rounded;
    } else if (titulo.toLowerCase().contains('meta')) {
      icon = Icons.flag_outlined;
    } else if (tipo == 'alerta') {
      icon = Icons.warning_amber_rounded;
    }

    return Material(
      color: isLida ? _surface : const Color(0xFFF0F5F9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: isLida ? _border : const Color(0xFFD4E2EC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Tooltip(
        message: isLida ? _getTipoLabel(tipo) : 'Clique para marcar como lida',
        child: InkWell(
          onTap:
              !_isProcessing && (canRead || _destinoNotificacao(notif) != null)
              ? () => _abrirNotificacao(notif)
              : null,
          mouseCursor: canRead
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          hoverColor: _primary.withValues(alpha: 0.035),
          splashColor: _primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 22, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: isLida
                              ? FontWeight.w500
                              : FontWeight.w600,
                          height: 1.4,
                          color: _foreground,
                        ),
                      ),
                      if (mensagem.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          mensagem,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            height: 1.6,
                            color: _secondary,
                          ),
                        ),
                      ],
                      if (dataHora.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          dataHora,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: _secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isLida) ...[
                  const SizedBox(width: 10),
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 5),
                    decoration: const BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

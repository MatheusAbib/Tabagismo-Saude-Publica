import 'package:tabagismo_app/widgets/shared/modal_blur.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';

class HomeMetasWidget extends StatefulWidget {
  final Map<String, dynamic> userData;
  final VoidCallback onRefresh;

  const HomeMetasWidget({
    Key? key,
    required this.userData,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<HomeMetasWidget> createState() => _HomeMetasWidgetState();
}

class _HomeMetasWidgetState extends State<HomeMetasWidget> {
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF333333);
  static const Color secondary = Color(0xFF4E4E4E);

  static const Color mintLight = Color(0xFFD9F0E6);
  static const Color mintMid = Color(0xFFB8E4D2);
  static const Color mintDark = Color(0xFF2F7A63);

  static const Color lavenderLight = Color(0xFFE8E5F4);
  static const Color lavenderDark = Color(0xFF65568D);

  static const Color blueLight = Color(0xFFE1EDF6);
  static const Color blueDark = Color(0xFF426E8C);

  static const Color terraLight = Color(0xFFF2D9CC);
  static const Color terraDark = Color(0xFF8F4A2C);

  late Map<String, dynamic> _userData;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _userData = widget.userData;
  }

  @override
  void didUpdateWidget(covariant HomeMetasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _userData = widget.userData;
  }

  DateTime? _getStopDate() {
    final raw = _userData['stopDate']?.toString();
    if (raw == null || raw.isEmpty || raw == 'null') return null;

    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  int? _getTargetDays() {
    return int.tryParse(_userData['targetDays']?.toString() ?? '');
  }

  int? _getCigarettesPerDay() {
    return int.tryParse(_userData['cigarrosPorDia']?.toString() ?? '');
  }

  double? _getPackPrice() {
    return double.tryParse(_userData['valorCarteira']?.toString() ?? '');
  }

  int _daysWithoutSmoking(DateTime? date) {
    if (date == null) return 0;

    final today = DateTime.now();
    final currentDay = DateTime(today.year, today.month, today.day);
    final startDay = DateTime(date.year, date.month, date.day);

    return currentDay.difference(startDay).inDays.clamp(0, 999999);
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  DateTime? _parseDate(String value) {
    final parts = value.trim().split('/');
    if (parts.length != 3) return null;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);

    if (day == null || month == null || year == null) return null;
    if (year < 1900 || year > DateTime.now().year) return null;

    final date = DateTime(year, month, day);

    if (date.day != day ||
        date.month != month ||
        date.year != year ||
        date.isAfter(DateTime.now())) {
      return null;
    }

    return date;
  }

  String _formatMoney(double value) {
    final parts = value.toStringAsFixed(2).split('.');
    final formatted = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'R\$ $formatted,${parts[1]}';
  }

  Future<void> _saveGoal(
    DateTime stopDate,
    int targetDays, {
    int? cigarrosPorDia,
    double? valorCarteira,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final formattedDate =
          '${stopDate.year}-${stopDate.month.toString().padLeft(2, '0')}-${stopDate.day.toString().padLeft(2, '0')}';

      final authService = AuthService();

      await authService.updateGoal(
        formattedDate,
        targetDays,
        cigarrosPorDia,
        valorCarteira,
      );

      final response = await authService.getUserData();
      final user = response['user'];

      if (!mounted) return;

      setState(() {
        if (user != null) {
          final savedDate = user['stop_date']?.toString();

          if (savedDate != null &&
              savedDate.isNotEmpty &&
              savedDate != 'null') {
            _userData['stopDate'] = savedDate;
          }

          final savedTarget = int.tryParse(
            user['target_days']?.toString() ?? '',
          );

          if (savedTarget != null && savedTarget > 0) {
            _userData['targetDays'] = savedTarget;
          }

          final savedCigarettes = int.tryParse(
            user['cigarros_por_dia']?.toString() ?? '',
          );

          if (savedCigarettes != null && savedCigarettes > 0) {
            _userData['cigarrosPorDia'] = savedCigarettes;
          }

          final savedPrice = double.tryParse(
            user['valor_carteira']?.toString() ?? '',
          );

          if (savedPrice != null && savedPrice > 0) {
            _userData['valorCarteira'] = savedPrice;
          }
        }
      });

      widget.onRefresh();
      ToastService.showSuccess(context, 'Meta definida com sucesso!');
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, 'Erro ao salvar meta: $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showGoalModal() {
    final stopDate = _getStopDate();
    final targetDays = _getTargetDays();
    final cigarettes = _getCigarettesPerDay();
    final packPrice = _getPackPrice();

    final dateController = TextEditingController(
      text: stopDate != null ? _formatDate(stopDate) : '',
    );

    final targetController = TextEditingController(
      text: targetDays?.toString() ?? '',
    );

    final cigarettesController = TextEditingController(
      text: cigarettes?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: packPrice?.toStringAsFixed(2).replaceAll('.', ',') ?? '',
    );

    const modalBackground = Color(0xFFFFFDF9);
    const modalSurface = Color(0xFFFFFDF9);
    const modalPrimary = Color(0xFF2F7A63);
    const modalPrimaryLight = Color(0xFFD9F0E6);
    const modalText = Color(0xFF333333);
    const modalSecondary = Color(0xFF667078);
    const modalBorder = Color(0xFFDCE5DF);

    showBlurDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);
        final isMobile = screenSize.width < 768;
        final keyboardHeight = MediaQuery.viewInsetsOf(dialogContext).bottom;

        void saveGoal() {
          final parsedDate = _parseDate(dateController.text);
          final parsedTarget = int.tryParse(targetController.text);
          final parsedCigarettes = int.tryParse(cigarettesController.text);
          final parsedPrice = double.tryParse(
            priceController.text.replaceAll(',', '.'),
          );

          if (parsedDate == null || parsedTarget == null || parsedTarget <= 0) {
            ToastService.showWarning(
              context,
              'Preencha a data (DD/MM/AAAA) e a meta corretamente',
            );
            return;
          }

          if (cigarettesController.text.trim().isNotEmpty &&
              (parsedCigarettes == null || parsedCigarettes <= 0)) {
            ToastService.showWarning(
              context,
              'Informe uma quantidade válida de cigarros por dia.',
            );
            return;
          }

          if (priceController.text.trim().isNotEmpty &&
              (parsedPrice == null ||
                  !parsedPrice.isFinite ||
                  parsedPrice <= 0)) {
            ToastService.showWarning(
              context,
              'Informe um preço válido para o maço de cigarros.',
            );
            return;
          }

          Navigator.pop(dialogContext);

          _saveGoal(
            parsedDate,
            parsedTarget,
            cigarrosPorDia: parsedCigarettes,
            valorCarteira: parsedPrice,
          );
        }

        return Dialog(
          backgroundColor: const Color(0xFFFFFDF9),
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 24,
            vertical: isMobile ? 16 : 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: modalBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 580,
              maxHeight:
                  screenSize.height - keyboardHeight - (isMobile ? 32 : 48),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 18 : 24,
                    vertical: isMobile ? 16 : 20,
                  ),
                  decoration: const BoxDecoration(
                    color: modalBackground,
                    border: Border(bottom: BorderSide(color: modalBorder)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: isMobile ? 40 : 44,
                        height: isMobile ? 40 : 44,
                        decoration: BoxDecoration(
                          color: modalPrimaryLight,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.flag_outlined,
                          color: modalPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stopDate == null
                                  ? 'Definir minha meta'
                                  : 'Editar minha meta',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: isMobile ? 23 : 26,
                                fontWeight: FontWeight.w600,
                                color: modalText,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Acompanhamento pessoal',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: isMobile ? 11 : 12,
                                color: modalSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        tooltip: 'Fechar',
                        style: IconButton.styleFrom(
                          side: const BorderSide(color: modalBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: const Icon(
                          Icons.close,
                          size: 19,
                          color: modalSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isMobile ? 18 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'INFORMAÇÕES DA META',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: modalPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Informe a data em que parou de fumar e estabeleça sua meta de acompanhamento.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            height: 1.55,
                            color: modalSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _buildFormField(
                          label: 'Data em que parou de fumar',
                          description: 'Informe o primeiro dia sem fumar.',
                          icon: Icons.calendar_today_outlined,
                          iconColor: modalPrimary,
                          controller: dateController,
                          hint: 'DD/MM/AAAA',
                          keyboardType: TextInputType.datetime,
                          inputFormatters: [
                            TextInputFormatter.withFunction((
                              oldValue,
                              newValue,
                            ) {
                              final raw = newValue.text.replaceAll(
                                RegExp(r'[^0-9]'),
                                '',
                              );
                              final digits = raw.length > 8
                                  ? raw.substring(0, 8)
                                  : raw;
                              final buffer = StringBuffer();

                              for (var i = 0; i < digits.length; i++) {
                                if (i == 2 || i == 4) {
                                  buffer.write('/');
                                }
                                buffer.write(digits[i]);
                              }

                              final formatted = buffer.toString();

                              return TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _buildFormField(
                          label: 'Meta de dias sem fumar',
                          description:
                              'Quantos dias deseja permanecer sem fumar?',
                          icon: Icons.flag_outlined,
                          iconColor: modalPrimary,
                          controller: targetController,
                          hint: 'Ex.: 30, 60, 90',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        const SizedBox(height: 28),
                        const Divider(height: 1, color: modalBorder),
                        const SizedBox(height: 26),
                        const Text(
                          'CÁLCULO DE ECONOMIA',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: modalPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Informe seu consumo anterior e o preço de um maço para calcular os cigarros evitados e o dinheiro economizado. Estes campos são opcionais.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            height: 1.55,
                            color: modalSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _buildFormField(
                          label: 'Consumo diário de cigarros',
                          description:
                              'Quantos cigarros você costumava fumar por dia?',
                          icon: Icons.smoke_free_outlined,
                          iconColor: modalPrimary,
                          controller: cigarettesController,
                          hint: 'Ex.: 20',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        const SizedBox(height: 18),
                        _buildFormField(
                          label: 'Preço de um maço de cigarros',
                          description:
                              'Quanto você costumava pagar por um maço de 20 cigarros?',
                          icon: Icons.payments_outlined,
                          iconColor: modalPrimary,
                          controller: priceController,
                          hint: '0,00',
                          prefixText: 'R\$ ',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: false,
                          ),
                          inputFormatters: [
                            TextInputFormatter.withFunction((
                              oldValue,
                              newValue,
                            ) {
                              final texto = newValue.text.replaceAll('.', ',');

                              if (!RegExp(
                                r'^\d{0,6}(,\d{0,2})?$',
                              ).hasMatch(texto)) {
                                return oldValue;
                              }

                              return newValue.copyWith(text: texto);
                            }),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: modalSecondary,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sua economia é estimada considerando o preço de um maço com 20 cigarros e seu consumo diário anterior.',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  height: 1.5,
                                  color: modalSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 18 : 24,
                    vertical: isMobile ? 14 : 18,
                  ),
                  decoration: const BoxDecoration(
                    color: modalSurface,
                    border: Border(top: BorderSide(color: modalBorder)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: modalText,
                            side: const BorderSide(color: modalBorder),
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: saveGoal,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Salvar meta'),
                          style: FilledButton.styleFrom(
                            backgroundColor: modalPrimary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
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
        );
      },
    ).then((_) {
      dateController.dispose();
      targetController.dispose();
      cigarettesController.dispose();
      priceController.dispose();
    });
  }

  Widget _buildFormField({
    required String label,
    required String description,
    required IconData icon,
    required Color iconColor,
    required TextEditingController controller,
    required String hint,
    required TextInputType keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
  }) {
    const fieldBackground = Color(0xFFFFFDF9);
    const fieldText = Color(0xFF333333);
    const fieldSecondary = Color(0xFF667078);
    const fieldPrimary = Color(0xFF2F7A63);
    const fieldBorder = Color(0xFFDCE5DF);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: fieldText,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            color: fieldSecondary,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: fieldText,
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefixText,
            prefixStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fieldPrimary,
            ),
            hintStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: fieldSecondary,
            ),
            prefixIcon: Icon(icon, color: fieldPrimary, size: 19),
            filled: true,
            fillColor: fieldBackground,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: fieldBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: fieldPrimary, width: 1.5),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stopDate = _getStopDate();
    final targetDays = _getTargetDays();
    final cigarettes = _getCigarettesPerDay();
    final packPrice = _getPackPrice();

    final days = _daysWithoutSmoking(stopDate);
    final progress = targetDays != null && targetDays > 0
        ? (days / targetDays).clamp(0.0, 1.0)
        : 0.0;

    final cigarettesAvoided = cigarettes != null && stopDate != null
        ? days * cigarettes
        : 0;

    final savings = packPrice != null && cigarettes != null && stopDate != null
        ? cigarettesAvoided * (packPrice / 20)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 700;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProgressPanel(
              isMobile: isMobile,
              stopDate: stopDate,
              days: days,
              targetDays: targetDays,
              progress: progress,
            ),
            const SizedBox(height: 18),
            _buildStatistics(
              constraints.maxWidth,
              stopDate,
              cigarettes,
              packPrice,
              cigarettesAvoided,
              savings,
            ),
            if (stopDate != null && days >= 7) ...[
              const SizedBox(height: 34),
              _buildAchievements(days),
            ],
          ],
        );
      },
    );
  }

  Widget _buildProgressPanel({
    required bool isMobile,
    required DateTime? stopDate,
    required int days,
    required int? targetDays,
    required double progress,
  }) {
    return Material(
      color: mintLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: mintMid),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _saving ? null : _showGoalModal,
        mouseCursor: _saving
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        hoverColor: mintDark.withValues(alpha: 0.035),
        splashColor: mintDark.withValues(alpha: 0.08),
        highlightColor: mintDark.withValues(alpha: 0.04),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 23 : 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stopDate == null)
                _buildProgressHeading()
              else if (isMobile)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressHeading(),
                    const SizedBox(height: 23),
                    _buildEditButton(),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildProgressHeading()),
                    const SizedBox(width: 20),
                    _buildEditButton(),
                  ],
                ),
              const SizedBox(height: 32),
              if (stopDate == null)
                _buildEmptyGoal()
              else ...[
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text(
                      '$days',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: isMobile ? 48 : 64,
                        fontWeight: FontWeight.w600,
                        height: 1,
                        color: mintDark,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 11),
                      child: Text(
                        days == 1 ? 'dia sem fumar' : 'dias sem fumar',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: isMobile ? 16 : 20,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Text(
                  'Início do acompanhamento: ${_formatDate(stopDate)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: secondary,
                  ),
                ),
                if (targetDays != null && targetDays > 0) ...[
                  const SizedBox(height: 33),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Progresso da meta',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: mintDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: surface,
                      valueColor: const AlwaysStoppedAnimation<Color>(mintDark),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    days >= targetDays
                        ? 'Meta de $targetDays dias alcançada'
                        : '$days de $targetDays dias',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: secondary,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeading() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.track_changes_outlined, size: 19, color: mintDark),
            SizedBox(width: 10),
            Text(
              'SEU PROGRESSO',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: mintDark,
              ),
            ),
          ],
        ),
        SizedBox(height: 13),
        Text(
          'Acompanhamento da meta',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: primary,
          ),
        ),
      ],
    );
  }

  Widget _buildEditButton() {
    return OutlinedButton.icon(
      onPressed: _saving ? null : _showGoalModal,
      icon: Icon(
        _getStopDate() == null ? Icons.add_rounded : Icons.edit_outlined,
        size: 17,
      ),
      label: Text(_getStopDate() == null ? 'Definir meta' : 'Editar meta'),
      style: OutlinedButton.styleFrom(
        foregroundColor: mintDark,
        backgroundColor: surface,
        side: const BorderSide(color: mintMid),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    );
  }

  Widget _buildEmptyGoal() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: mintMid.withValues(alpha: 0.35),
                    ),
                  ),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: mintMid),
                    ),
                  ),
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: mintMid.withValues(alpha: 0.65),
                    ),
                    child: const Icon(
                      Icons.flag_outlined,
                      color: mintDark,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Sua meta ainda não foi definida',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: primary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: const Text(
                'Registre a data de parada e o prazo que deseja alcançar para acompanhar sua evolução.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.7,
                  color: secondary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _showGoalModal,
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Configurar minha meta'),
              style: FilledButton.styleFrom(
                backgroundColor: mintDark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics(
    double width,
    DateTime? stopDate,
    int? cigarettes,
    double? packPrice,
    int cigarettesAvoided,
    double savings,
  ) {
    final isMobile = width < 650;
    final hasStopDate = stopDate != null;
    final hasConsumption = cigarettes != null && cigarettes > 0;
    final hasPrice = packPrice != null && packPrice > 0;

    final first = _buildStatistic(
      icon: Icons.smoke_free_outlined,
      label: 'Cigarros não fumados',
      value: hasStopDate && hasConsumption ? '$cigarettesAvoided' : null,
      detail: !hasStopDate
          ? 'Defina sua meta e informe seu consumo anterior para acompanhar essa estimativa.'
          : !hasConsumption
          ? 'Informe quantos cigarros costumava fumar por dia.'
          : 'Baseado em $cigarettes cigarros por dia',
      background: blueLight,
      accent: blueDark,
    );

    final second = _buildStatistic(
      icon: Icons.savings_outlined,
      label: 'Economia estimada',
      value: hasStopDate && hasConsumption && hasPrice
          ? _formatMoney(savings)
          : null,
      detail: !hasStopDate
          ? 'Configure sua meta, seu consumo e o preço do maço para calcular sua economia.'
          : !hasConsumption && !hasPrice
          ? 'Informe seu consumo anterior e o preço do maço.'
          : !hasConsumption
          ? 'Informe seu consumo anterior de cigarros.'
          : !hasPrice
          ? 'Informe o valor médio da carteira de cigarros.'
          : 'Estimativa com base no preço do maço',
      background: lavenderLight,
      accent: lavenderDark,
    );

    if (isMobile) {
      return Column(children: [first, const SizedBox(height: 16), second]);
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      ),
    );
  }

  Widget _buildStatistic({
    required IconData icon,
    required String label,
    required String? value,
    required String detail,
    required Color background,
    required Color accent,
  }) {
    final isEmpty = value == null;

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isEmpty && !_saving ? _showGoalModal : null,
        mouseCursor: isEmpty && !_saving
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        hoverColor: accent.withValues(alpha: 0.04),
        splashColor: accent.withValues(alpha: 0.08),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 185),
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _iconBox(icon, accent.withValues(alpha: 0.16), accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    value ?? 'Aguardando dados',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: isEmpty ? 19 : 30,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: secondary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
              if (isEmpty) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: accent.withValues(alpha: 0.18)),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Configurar dados',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: accent),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAchievements(int days) {
    final achievements = <Widget>[];

    if (days >= 7) {
      achievements.add(
        _buildAchievement(
          Icons.emoji_events_outlined,
          '7 dias',
          mintLight,
          mintDark,
        ),
      );
    }

    if (days >= 30) {
      achievements.add(
        _buildAchievement(
          Icons.star_outline,
          '1 mês',
          lavenderLight,
          lavenderDark,
        ),
      );
    }

    if (days >= 365) {
      achievements.add(
        _buildAchievement(
          Icons.workspace_premium_outlined,
          '1 ano',
          terraLight,
          terraDark,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Conquistas alcançadas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: primary,
          ),
        ),
        const SizedBox(height: 17),
        Wrap(spacing: 12, runSpacing: 12, children: achievements),
      ],
    );
  }

  Widget _buildAchievement(
    IconData icon,
    String label,
    Color background,
    Color foreground,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foreground.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBox(
    IconData icon,
    Color background,
    Color foreground, {
    double size = 43,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: foreground, size: 22),
    );
  }
}

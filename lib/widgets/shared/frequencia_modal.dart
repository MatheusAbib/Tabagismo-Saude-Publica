import 'package:flutter/material.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

class FrequenciaModal extends StatefulWidget {
  final List<dynamic> presencas;
  final Map<String, dynamic> estatisticas;
  final String titulo;
  final String subtitulo;

  const FrequenciaModal({
    super.key,
    required this.presencas,
    required this.estatisticas,
    required this.titulo,
    required this.subtitulo,
  });

  static Future<void> show(
    BuildContext context, {
    required List<dynamic> presencas,
    required Map<String, dynamic> estatisticas,
    String titulo = 'Minhas presenças',
    String subtitulo = 'Histórico de frequência',
  }) {
    return showBlurDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (context) {
        final size = MediaQuery.sizeOf(context);

        return Dialog(
          backgroundColor: const Color(0xFFFFFDF9),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE4E0D6)),
          ),
          insetPadding: EdgeInsets.symmetric(
            horizontal: size.width < 600 ? 12 : 24,
            vertical: 20,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 700,
              maxHeight: size.height * 0.85,
            ),
            child: FrequenciaModal(
              presencas: presencas,
              estatisticas: estatisticas,
              titulo: titulo,
              subtitulo: subtitulo,
            ),
          ),
        );
      },
    );
  }

  @override
  State<FrequenciaModal> createState() => _FrequenciaModalState();
}

class _FrequenciaModalState extends State<FrequenciaModal> {
  static const _accentColor = Color(0xFF426E8C);
  static const _successColor = Color(0xFF2E8B6A);
  static const _warningColor = Color(0xFFD97706);
  static const _dangerColor = Color(0xFFC65D47);

  @override
  Widget build(BuildContext context) {
    if (widget.presencas.isEmpty) {
      return _buildEstadoVazio();
    }

    return _buildHistoricoPresencasContent(
      widget.presencas,
      widget.estatisticas,
    );
  }

  Widget _buildEstadoVazio() {
    final paciente = widget.titulo == 'Minhas presenças';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.titulo,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitulo,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Color(0xFF667078),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF667078)),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE4E0D6)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.025),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _accentColor.withOpacity(0.12)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _accentColor.withOpacity(0.07),
                    ),
                    child: Container(
                      width: 84,
                      height: 84,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _accentColor.withOpacity(0.12),
                      ),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _accentColor,
                        ),
                        child: const Icon(
                          Icons.event_available_outlined,
                          color: Colors.white,
                          size: 27,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Nenhuma frequência registrada',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Text(
                      paciente
                          ? 'Seu histórico de presença será disponibilizado conforme as frequências forem registradas.'
                          : 'O histórico de presença do paciente será disponibilizado conforme as frequências forem registradas.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        height: 1.6,
                        color: Color(0xFF667078),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE4E0D6)),
        Padding(
          padding: const EdgeInsets.all(20),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: _accentColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Fechar'),
          ),
        ),
      ],
    );
  }

  String _formatarData(dynamic valor) {
    final data = DateTime.tryParse(valor.toString());

    if (data == null) return 'Data não informada';

    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  Widget _buildModalHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onClose,
    Widget? action,
    Color iconColor = const Color(0xFF426E8C),
    Color iconBackground = const Color(0xFFE1EDF6),
  }) {
    final mobile = MediaQuery.sizeOf(context).width < 600;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: mobile ? 16 : 22, vertical: 18),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFDF9),
        border: Border(bottom: BorderSide(color: Color(0xFFE6E5DF))),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: mobile ? 16 : 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF667078),
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action],
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap:
                  onClose ??
                  () => Navigator.of(context, rootNavigator: true).pop(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE6E5DF)),
                ),
                child: const Icon(
                  Icons.close,
                  color: Color(0xFF667078),
                  size: 19,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricoPresencasContent(
    List<dynamic> presencas,
    Map<String, dynamic> estatisticas,
  ) {
    final mobile = MediaQuery.sizeOf(context).width < 600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildModalHeader(
          icon: Icons.history_outlined,
          title: widget.titulo,
          subtitle: widget.subtitulo,
        ),
        Flexible(
          fit: FlexFit.loose,
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.all(mobile ? 16 : 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildEstatisticasCard(estatisticas),
                const SizedBox(height: 24),
                const Row(
                  children: [
                    Icon(
                      Icons.fact_check_outlined,
                      size: 20,
                      color: Color(0xFF426E8C),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Registros de presença',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF333333),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildListaPresencasModal(presencas),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEstatisticasCard(Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _successColor.withOpacity(0.1),
            _accentColor.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _successColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Estatísticas',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      "${stats['percentual']}%",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: _successColor,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Presença',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 50, color: const Color(0xFFDCE5EB)),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      stats['presentes'].toString(),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: _successColor,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Presentes',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 50, color: const Color(0xFFDCE5EB)),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      stats['faltas'].toString(),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: _dangerColor,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Faltas',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value:
                (stats['presentes'] ?? 0) /
                ((stats['presentes'] ?? 0) + (stats['faltas'] ?? 0) > 0
                    ? (stats['presentes'] ?? 0) + (stats['faltas'] ?? 0)
                    : 1),
            backgroundColor: _dangerColor.withOpacity(0.2),
            color: _successColor,
            borderRadius: BorderRadius.circular(10),
            minHeight: 8,
          ),
        ],
      ),
    );
  }

  Widget _buildListaPresencasModal(List<dynamic> presencas) {
    if (presencas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8F3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Column(
            children: [
              Icon(Icons.hourglass_empty, size: 48, color: Color(0xFF94A3B8)),
              SizedBox(height: 12),
              Text(
                'Nenhum registro de presença encontrado',
                style: TextStyle(color: Color(0xFF64748B), fontFamily: 'Inter'),
              ),
            ],
          ),
        ),
      );
    }

    Map<String, Color> statusColors = {
      'presente': _successColor,
      'falta': _dangerColor,
    };

    String getStatusText(String status) {
      switch (status) {
        case 'presente':
          return 'Presente';
        case 'falta':
          return 'Falta';
        default:
          return status;
      }
    }

    String getObservacaoText(String? observacao) {
      if (observacao == '1- Está fumando') return 'Fumando';
      if (observacao == '2- Sem fumar') return 'Sem fumar';
      return '-';
    }

    Color getObservacaoColor(String? observacao) {
      if (observacao == '1- Está fumando') return _warningColor;
      if (observacao == '2- Sem fumar') return _accentColor;
      return const Color(0xFF94A3B8);
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: presencas.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
        itemBuilder: (context, index) {
          final p = presencas[index];
          final status = p['status'];
          final observacao = p['observacao_semanal'] ?? p['observacoes'];
          final color = statusColors[status] ?? Colors.grey;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatarData(p['data']),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A),
                          fontFamily: 'Inter',
                        ),
                      ),
                      if (observacao != null && observacao.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: getObservacaoColor(observacao),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                getObservacaoText(observacao),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: getObservacaoColor(observacao),
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    getStatusText(status),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

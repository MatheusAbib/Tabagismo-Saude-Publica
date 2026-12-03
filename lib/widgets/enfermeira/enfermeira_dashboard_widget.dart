import 'package:tabagismo_app/widgets/shared/solicitacoes_pos_tratamento_widget.dart';
import 'package:tabagismo_app/widgets/shared/button_states.dart';
import 'package:tabagismo_app/widgets/shared/indicadores_assistenciais_widget.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/pdf_service.dart';
import 'package:tabagismo_app/services/toast_service.dart';

class DashboardWidget extends StatefulWidget {
  final int upaId;

  const DashboardWidget({super.key, required this.upaId});

  @override
  State<DashboardWidget> createState() => _DashboardWidgetState();
}

class _DashboardWidgetState extends State<DashboardWidget> {
  static const Color _background = Color(0xFFFEFDFC);
  static const Color _surface = Colors.white;
  static const Color _surfaceSoft = Color(0xFFF7F8FA);
  static const Color _border = Color(0xFFE4E0D6);
  static const Color _accentColor = Color(0xFF426E8C);
  static const Color _accentSoft = Color(0xFFE1EDF6);
  static const Color _textPrimary = Color(0xFF333333);
  static const Color _textSecondary = Color(0xFF667078);
  static const Color _successColor = Color(0xFF397C69);
  static const Color _warningColor = Color(0xFFB87935);
  static const Color _dangerColor = Color(0xFFC65D47);

  Map<String, dynamic> _stats = {};

  bool _carregando = true;
  bool _exportando = false;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    if (!mounted) return;

    setState(() => _carregando = true);

    try {
      final stats = await AuthService().getEnfermeiraDashboardStats();

      if (!mounted) return;

      setState(() {
        _stats = stats;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _carregando = false);
      ToastService.showError(context, 'Erro ao carregar dados: $e');
    }
  }

  Future<void> _exportarPDF() async {
    if (_exportando) return;

    setState(() => _exportando = true);

    try {
      final auth = AuthService();
      final response = await auth.getUserData();
      final usuario = _asMap(response['user']);
      final sessao = await auth.getSavedUser();
      final usuarioSessao = _asMap(sessao?['user']);

      final nome = usuario['nomeCompleto']?.toString().trim() ?? '';
      final nomeUPA = usuarioSessao['upa_nome']?.toString().trim() ?? '';
      final upaId = _parseToInt(usuario['upa_id']);

      if (nome.isEmpty || nomeUPA.isEmpty) {
        throw Exception(
          'Não foi possível identificar a profissional ou a unidade.',
        );
      }

      if (upaId <= 0 ||
          upaId != widget.upaId ||
          upaId != _parseToInt(usuarioSessao['upa_id']) ||
          _parseToInt(usuario['id']) != _parseToInt(usuarioSessao['id'])) {
        throw Exception(
          'Os dados da sessão precisam ser atualizados. Entre novamente.',
        );
      }

      if (!mounted) return;

      await PdfService.gerarRelatorioDashboardCompleto(
        _stats,
        <String, dynamic>{},
        nome,
        nomeUPA,
        cpfResponsavel: usuario['cpf']?.toString(),
      );

      if (!mounted) return;

      ToastService.showSuccess(context, 'PDF gerado com sucesso!');
    } catch (e) {
      if (!mounted) return;

      ToastService.showError(context, 'Erro ao gerar PDF: $e');
    } finally {
      if (mounted) {
        setState(() => _exportando = false);
      }
    }
  }

  int _parseToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();

    if (value is String) {
      return int.tryParse(value) ??
          double.tryParse(value.replaceAll(',', '.'))?.toInt() ??
          0;
    }

    return 0;
  }

  double _parseToDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();

    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.')) ?? 0;
    }

    return 0;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    if (value is! List) return [];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _texto(dynamic value, {String fallback = 'Não informado'}) {
    if (value == null) return fallback;

    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _mesLabel(dynamic value) {
    final text = _texto(value, fallback: '-');
    final parts = text.split('-');

    if (parts.length >= 2) {
      const months = [
        'Jan',
        'Fev',
        'Mar',
        'Abr',
        'Mai',
        'Jun',
        'Jul',
        'Ago',
        'Set',
        'Out',
        'Nov',
        'Dez',
      ];

      final month = int.tryParse(parts[1]);

      if (month != null && month >= 1 && month <= 12) {
        return months[month - 1];
      }
    }

    return text;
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

    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(color: _accentColor, strokeWidth: 2.5),
      );
    }

    return ColoredBox(
      color: _background,
      child: RefreshIndicator(
        color: _accentColor,
        onRefresh: _carregarDados,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: width < 400 ? 12 : (mobile ? 16 : 32),
            vertical: mobile ? 20 : 28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SolicitacoesPosTratamentoWidget(enfermeira: true),
                  const SizedBox(height: 24),
                  _buildPageHeader(mobile),
                  const SizedBox(height: 28),
                  _buildStatsRow(),
                  const SizedBox(height: 30),
                  _buildSectionIntroduction(
                    'Perfil dos participantes',
                    'Informações demográficas e condições de saúde dos usuários.',
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 950) {
                        return Column(
                          children: [
                            _buildDemographicSection(),
                            const SizedBox(height: 16),
                            _buildHealthSection(),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildDemographicSection()),
                          const SizedBox(width: 16),
                          Expanded(child: _buildHealthSection()),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 30),
                  _buildSectionIntroduction(
                    'Acompanhamento do tratamento',
                    'Indicadores assistenciais e registros clínicos da unidade.',
                  ),
                  const SizedBox(height: 16),
                  _buildEvolucaoSection(),
                  const SizedBox(height: 30),
                  _buildSectionIntroduction(
                    'Histórico de matrículas',
                    'Quantidade de matrículas registradas ao longo dos meses.',
                  ),
                  const SizedBox(height: 16),
                  _buildChartSection(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeader(bool mobile) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PAINEL DE ACOMPANHAMENTO',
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
          'Visão geral',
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
          'Acompanhe os dados das matrículas e a evolução dos participantes.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.6,
            color: _textSecondary,
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: _carregando ? null : _carregarDados,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Atualizar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _accentColor,
            side: const BorderSide(color: _border),
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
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
        ElevatedButton.icon(
          onPressed: _exportando ? null : _exportarPDF,
          icon: _exportando
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_outlined, size: 18),
          label: Text(_exportando ? 'Gerando...' : 'Exportar PDF'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _accentColor,
            foregroundColor: Colors.white,
            disabledBackgroundColor: ButtonStates.disabledBackground,
            disabledForegroundColor: ButtonStates.disabledForeground,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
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
    );

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 20), actions],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: title),
        const SizedBox(width: 20),
        actions,
      ],
    );
  }

  Widget _buildSectionIntroduction(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.5,
            color: _textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    final cards = [
      _DashboardStat(
        'Total de usuários',
        _parseToInt(_stats['totalUsuarios']).toString(),
        Icons.people_outline_rounded,
        _accentColor,
        _accentSoft,
      ),
      _DashboardStat(
        'Em espera',
        _parseToInt(_stats['totalEmEspera']).toString(),
        Icons.hourglass_empty_rounded,
        _warningColor,
        const Color(0xFFFAEEDC),
      ),
      _DashboardStat(
        'Matriculados',
        _parseToInt(_stats['totalMatriculados']).toString(),
        Icons.how_to_reg_outlined,
        _successColor,
        const Color(0xFFE7F2EC),
      ),
      _DashboardStat(
        'Cancelados',
        _parseToInt(_stats['totalCancelados']).toString(),
        Icons.person_off_outlined,
        _dangerColor,
        const Color(0xFFF8ECEA),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1000 ? 4 : (width < 300 ? 1 : 2);
        final gap = width < 400 ? 10.0 : 14.0;
        final cardWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards.map((stat) {
            return SizedBox(width: cardWidth, child: _buildStatCard(stat));
          }).toList(),
        );
      },
    );
  }

  Widget _buildStatCard(_DashboardStat stat) {
    return Container(
      constraints: const BoxConstraints(minHeight: 160),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: stat.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: stat.color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: stat.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(stat.icon, color: stat.color, size: 23),
          ),
          const SizedBox(height: 20),
          Text(
            stat.value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 34,
              fontWeight: FontWeight.w600,
              letterSpacing: -1,
              height: 1.1,
              color: stat.color,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            stat.label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF63889F).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: const Color(0xFF63889F), size: 21),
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
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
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
          ),
          const Divider(height: 1, thickness: 1, color: _border),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );
  }

  Widget _buildDemographicSection() {
    final maiores = _parseToInt(_stats['maiores18']);
    final menores = _parseToInt(_stats['menores18']);

    return _buildPanel(
      title: 'Demografia',
      subtitle: 'Faixa etária e distribuição por sexo',
      icon: Icons.groups_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 340) {
                return Column(
                  children: [
                    _buildInfoItem(
                      'Maiores de 18 anos',
                      '$maiores usuários',
                      Icons.person_outline,
                      _accentColor,
                    ),
                    const SizedBox(height: 10),
                    _buildInfoItem(
                      'Menores de 18 anos',
                      '$menores usuários',
                      Icons.child_care_outlined,
                      _successColor,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: _buildInfoItem(
                      'Maiores de 18 anos',
                      '$maiores usuários',
                      Icons.person_outline,
                      _accentColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildInfoItem(
                      'Menores de 18 anos',
                      '$menores usuários',
                      Icons.child_care_outlined,
                      _successColor,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          _buildSexoDistribution(_asList(_stats['distribuicaoSexo'])),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: _cardDecoration(color: _surfaceSoft, radius: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              height: 1.4,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSexoDistribution(List<Map<String, dynamic>> sexoData) {
    int masculino = 0;
    int feminino = 0;
    int outro = 0;

    for (final item in sexoData) {
      final sexo = _texto(item['sexo'], fallback: '').toLowerCase();
      final total = _parseToInt(item['total']);

      if (sexo == 'masculino') {
        masculino += total;
      } else if (sexo == 'feminino') {
        feminino += total;
      } else {
        outro += total;
      }
    }

    final total = masculino + feminino + outro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Distribuição por sexo',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: _textPrimary,
          ),
        ),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: total == 0
                ? const ColoredBox(color: _border)
                : Row(
                    children: [
                      if (masculino > 0)
                        Expanded(
                          flex: masculino,
                          child: const ColoredBox(color: _accentColor),
                        ),
                      if (feminino > 0)
                        Expanded(
                          flex: feminino,
                          child: const ColoredBox(color: _successColor),
                        ),
                      if (outro > 0)
                        Expanded(
                          flex: outro,
                          child: const ColoredBox(color: _warningColor),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 18),
        _buildDistributionItem('Masculino', masculino, total, _accentColor),
        const SizedBox(height: 12),
        _buildDistributionItem('Feminino', feminino, total, _successColor),
        const SizedBox(height: 12),
        _buildDistributionItem('Outro', outro, total, _warningColor),
      ],
    );
  }

  Widget _buildDistributionItem(
    String label,
    int value,
    int total,
    Color color,
  ) {
    final percentage = total > 0 ? value / total * 100 : 0.0;

    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 48,
          child: Text(
            '${percentage.toStringAsFixed(1)}%',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: _textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHealthSection() {
    final cancer = _parseToInt(_stats['usuariosComCancer']);
    final cardiovascular = _parseToInt(_stats['usuariosComCardiovascular']);
    final score = _parseToDouble(_stats['mediaScoreFagestrom']);

    String classificacao;

    if (score <= 2) {
      classificacao = 'Muito baixa';
    } else if (score <= 4) {
      classificacao = 'Baixa';
    } else if (score == 5) {
      classificacao = 'Média';
    } else if (score <= 7) {
      classificacao = 'Elevada';
    } else {
      classificacao = 'Muito elevada';
    }

    return _buildPanel(
      title: 'Saúde dos participantes',
      subtitle: 'Condições registradas e dependência de nicotina',
      icon: Icons.monitor_heart_outlined,
      child: Column(
        children: [
          _buildHealthItem(
            'Pacientes com câncer',
            cancer.toString(),
            Icons.health_and_safety_outlined,
            _dangerColor,
          ),
          const SizedBox(height: 10),
          _buildHealthItem(
            'Condições cardiovasculares',
            cardiovascular.toString(),
            Icons.favorite_border_rounded,
            _warningColor,
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: _accentSoft.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _accentColor.withValues(alpha: 0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      color: _accentColor,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Teste de Fagerström',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.4,
                          color: _textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      score.toStringAsFixed(1),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: _accentColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        '/ 10 pontos',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: _textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (score / 10).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white,
                    color: _accentColor,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Dependência média: $classificacao',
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
    );
  }

  Widget _buildHealthItem(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(color: _surfaceSoft, radius: 11),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: _textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvolucaoSection() {
    return IndicadoresAssistenciaisWidget(stats: _stats);
  }

  Widget _buildChartSection() {
    final usuariosPorMes = _asList(_stats['usuariosPorMes']);

    return _buildPanel(
      title: 'Matrículas por mês',
      subtitle: 'Histórico de registros de matrículas',
      icon: Icons.bar_chart_rounded,
      child: usuariosPorMes.isEmpty
          ? _buildEmptyState(
              Icons.insert_chart_outlined,
              'Nenhuma matrícula registrada',
              'O histórico aparecerá quando houver dados disponíveis.',
            )
          : _buildBarChart(usuariosPorMes.reversed.toList()),
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> dados) {
    final maxValor = dados.fold<int>(0, (current, item) {
      return math.max(current, _parseToInt(item['total']));
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 600;
        final barWidth = mobile ? 48.0 : 68.0;
        final chartWidth = math.max(
          constraints.maxWidth,
          dados.length * (barWidth + 14),
        );

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: chartWidth,
            height: 255,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: dados.map((item) {
                final total = _parseToInt(item['total']);
                final altura = maxValor > 0 ? total / maxValor * 185.0 : 0.0;

                return SizedBox(
                  width: barWidth,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '$total',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        height: 185,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: barWidth - 16,
                            height: math.max(altura, 2),
                            decoration: BoxDecoration(
                              color: total > 0 ? _accentColor : _border,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      Text(
                        _mesLabel(item['mes']),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 35),
      decoration: _cardDecoration(color: _surfaceSoft, radius: 11),
      child: Column(
        children: [
          Icon(icon, color: _accentColor, size: 30),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              height: 1.5,
              color: _textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardStat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;

  const _DashboardStat(
    this.label,
    this.value,
    this.icon,
    this.color,
    this.background,
  );
}

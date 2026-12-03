import 'package:flutter/material.dart';

class IndicadoresAssistenciaisWidget extends StatelessWidget {
  final Map<String, dynamic> stats;

  const IndicadoresAssistenciaisWidget({super.key, required this.stats});

  static const _border = Color(0xFFE4E0D6);
  static const _background = Color(0xFFF7F8FA);
  static const _primary = Color(0xFF333333);
  static const _secondary = Color(0xFF667078);
  static const _accent = Color(0xFF426E8C);
  static const _success = Color(0xFF397C69);
  static const _warning = Color(0xFFB57B42);
  static const _danger = Color(0xFFC65D47);
  static const _purple = Color(0xFF8564A7);

  static const _situacoes = {
    'em_tratamento': 'Em tratamento',
    'pos_tratamento': 'Em pós-tratamento',
    'encerrado': 'Encerrados',
    'interrompido': 'Interrompidos',
  };

  static const _categorias = {
    'fumando': 'Fumando',
    'reduzindo': 'Reduzindo',
    'sem_fumar': 'Sem fumar',
    'recaida': 'Recaída',
    'nao_informado': 'Não informado',
    'sem_registro': 'Sem registro',
  };

  static const _cores = {
    'fumando': _warning,
    'reduzindo': _accent,
    'sem_fumar': _success,
    'recaida': _danger,
    'nao_informado': _purple,
    'sem_registro': Color(0xFF8A8A85),
  };

  Map<String, dynamic> _map(dynamic value) {
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  int _numero(dynamic value) {
    return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  }

  Widget _texto(
    String texto, {
    double tamanho = 12,
    Color cor = _secondary,
    FontWeight peso = FontWeight.w400,
  }) {
    return Text(
      texto,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: tamanho,
        color: cor,
        fontWeight: peso,
        height: 1.5,
      ),
    );
  }

  Widget _painel(String titulo, String descricao, IconData icon, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: _accent, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _texto(
                      titulo,
                      tamanho: 17,
                      cor: _primary,
                      peso: FontWeight.w600,
                    ),
                    _texto(descricao, tamanho: 11),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }

  Widget _grade(List<Widget> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 520
            ? 2
            : 1;

        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map((item) => SizedBox(width: width, child: item))
              .toList(),
        );
      },
    );
  }

  Widget _card(String titulo, int valor, IconData icon, Color cor) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _background,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cor, size: 23),
          const SizedBox(height: 14),
          _texto('$valor', tamanho: 28, cor: _primary, peso: FontWeight.w600),
          _texto(titulo, peso: FontWeight.w500),
        ],
      ),
    );
  }

  Widget _distribuicao(String titulo, Map<String, dynamic> dados) {
    final total = _numero(dados['total']);
    final informados = _numero(dados['com_informacao']);
    final percentual = dados['percentual_sem_fumar'];

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _background,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _texto(titulo, tamanho: 14, cor: _primary, peso: FontWeight.w600),
          _texto('$total acompanhamentos', tamanho: 11),
          const SizedBox(height: 18),
          for (final item in _categorias.entries) ...[
            Row(
              children: [
                Expanded(child: _texto(item.value, tamanho: 11)),
                _texto(
                  '${_numero(dados[item.key])}',
                  cor: _primary,
                  peso: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                minHeight: 7,
                value: total > 0
                    ? (_numero(dados[item.key]) / total)
                          .clamp(0.0, 1.0)
                          .toDouble()
                    : 0.0,
                backgroundColor: _border,
                valueColor: AlwaysStoppedAnimation<Color>(_cores[item.key]!),
              ),
            ),
            const SizedBox(height: 13),
          ],
          const Divider(color: _border),
          _texto(
            percentual == null
                ? 'Sem fumar: indisponível'
                : 'Sem fumar: $percentual%',
            cor: _success,
            peso: FontWeight.w600,
          ),
          const SizedBox(height: 5),
          _texto(
            'Base: $informados acompanhamentos com informação clínica.',
            tamanho: 10,
          ),
        ],
      ),
    );
  }

  Widget _mensal(dynamic registros) {
    final dados = registros is List
        ? registros.whereType<Map>().map(_map).toList()
        : <Map<String, dynamic>>[];

    if (dados.isEmpty) {
      return _texto('Nenhum atendimento registrado no período.');
    }

    final maior = dados.fold<int>(
      0,
      (maximo, item) =>
          _numero(item['total']) > maximo ? _numero(item['total']) : maximo,
    );

    final categorias = _categorias.keys
        .where((item) => item != 'sem_registro')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: dados.map((item) {
                    final total = _numero(item['total']);

                    return SizedBox(
                      width: 80,
                      child: Column(
                        children: [
                          _texto(
                            '$total',
                            cor: _primary,
                            peso: FontWeight.w600,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 38,
                            height: 150,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: _background,
                              border: Border.all(color: _border),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                for (final categoria in categorias)
                                  if (_numero(item[categoria]) > 0)
                                    Tooltip(
                                      message:
                                          '${_categorias[categoria]}: ${_numero(item[categoria])}',
                                      child: Container(
                                        width: double.infinity,
                                        height: maior > 0
                                            ? _numero(item[categoria]) /
                                                  maior *
                                                  146
                                            : 0.0,
                                        color: _cores[categoria],
                                      ),
                                    ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _texto('${item['mes']}', tamanho: 10),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 10,
          children: categorias.map((categoria) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: _cores[categoria],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                _texto(_categorias[categoria]!, tamanho: 11),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final indicadores = _map(stats['indicadoresAssistenciais']);
    final acompanhamentos = _map(indicadores['acompanhamentos']);
    final atendimentos = _map(indicadores['atendimentos']);
    final clinica = _map(stats['evolucaoClinica']);
    final distribuicao = _map(clinica['por_situacao_assistencial']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _painel(
          'Acompanhamento assistencial',
          'Distribuição dos ciclos de acompanhamento.',
          Icons.medical_services_outlined,
          acompanhamentos.isEmpty
              ? _texto('Indicadores assistenciais indisponíveis.')
              : Column(
                  children: [
                    _grade([
                      _card(
                        'Em tratamento',
                        _numero(acompanhamentos['em_tratamento']),
                        Icons.groups_outlined,
                        _accent,
                      ),
                      _card(
                        'Em pós-tratamento',
                        _numero(acompanhamentos['pos_tratamento']),
                        Icons.monitor_heart_outlined,
                        _success,
                      ),
                      _card(
                        'Encerrados',
                        _numero(acompanhamentos['encerrados']),
                        Icons.task_alt_rounded,
                        _purple,
                      ),
                      _card(
                        'Interrompidos',
                        _numero(acompanhamentos['interrompidos']),
                        Icons.remove_circle_outline,
                        _danger,
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _grade([
                      _card(
                        'Pacientes acompanhados',
                        _numero(acompanhamentos['pacientes']),
                        Icons.people_outline,
                        _accent,
                      ),
                      _card(
                        'Total de atendimentos',
                        _numero(atendimentos['total']),
                        Icons.assignment_outlined,
                        _success,
                      ),
                      _card(
                        'Atendimentos pós-tratamento',
                        _numero(atendimentos['pos_tratamento']),
                        Icons.favorite_border,
                        _purple,
                      ),
                      _card(
                        'Pacientes atendidos',
                        _numero(atendimentos['pacientes_atendidos']),
                        Icons.person_outline,
                        _warning,
                      ),
                    ]),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        _painel(
          'Situação clínica',
          'Última situação registrada no prontuário de cada acompanhamento.',
          Icons.monitor_heart_outlined,
          distribuicao.isEmpty
              ? _texto('Indicadores clínicos indisponíveis.')
              : _grade(
                  _situacoes.entries.map((item) {
                    return _distribuicao(
                      item.value,
                      _map(distribuicao[item.key]),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 20),
        _painel(
          'Registros clínicos mensais',
          'Quantidade de atendimentos por situação registrada.',
          Icons.bar_chart_rounded,
          _mensal(clinica['registros_clinicos_mensais']),
        ),
      ],
    );
  }
}

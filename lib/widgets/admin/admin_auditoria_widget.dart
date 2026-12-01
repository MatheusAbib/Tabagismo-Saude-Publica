import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/api_service.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

class AdminAuditoriaWidget extends StatefulWidget {
  const AdminAuditoriaWidget({super.key});

  @override
  State<AdminAuditoriaWidget> createState() => _AdminAuditoriaWidgetState();
}

class _AdminAuditoriaWidgetState extends State<AdminAuditoriaWidget> {
  static const _accent = Color(0xFF426E8C);
  static const _accentSoft = Color(0xFFE1EDF6);
  static const _border = Color(0xFFE4E0D6);
  static const _primary = Color(0xFF333333);
  static const _secondary = Color(0xFF667078);
  static const _success = Color(0xFF2F7A63);
  static const _warning = Color(0xFFB88635);
  static const _danger = Color(0xFFC95858);
  static const _purple = Color(0xFF8564A7);
  static const _surfaceSoft = Color(0xFFF7F8FA);

  final _api = ApiService();
  final _busca = TextEditingController();
  final _inicio = TextEditingController();
  final _fim = TextEditingController();

  Timer? _debounce;
  int _requisicao = 0;
  int _pagina = 1;
  int _total = 0;
  int _paginas = 0;
  final int _limite = 15;

  bool _carregando = true;
  String? _erro;
  String? _tipo;
  String? _acao;
  String? _unidade;
  String? _resultado;
  String? _responsavel;

  List<Map<String, dynamic>> _registros = [];
  List<Map<String, dynamic>> _acoes = [];
  List<Map<String, dynamic>> _unidades = [];
  List<Map<String, dynamic>> _responsaveis = [];
  Map<String, dynamic> _estatisticas = {};

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    _inicio.dispose();
    _fim.dispose();
    super.dispose();
  }

  int _int(dynamic valor) => int.tryParse(valor?.toString() ?? '') ?? 0;

  String _texto(dynamic valor, [String padrao = 'Não informado']) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? padrao : texto;
  }

  List<Map<String, dynamic>> _lista(dynamic valor) {
    if (valor is! List) return [];
    return valor
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String _data(dynamic valor) {
    final data = DateTime.tryParse(valor?.toString() ?? '');
    if (data == null) return 'Não informado';

    String dois(int n) => n.toString().padLeft(2, '0');

    return '${dois(data.day)}/${dois(data.month)}/${data.year} às ${dois(data.hour)}:${dois(data.minute)}:${dois(data.second)}';
  }

  String? _dataIso(String valor) {
    if (valor.trim().isEmpty) return null;

    final partes = valor.trim().split('/');
    if (partes.length != 3) return null;

    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final ano = int.tryParse(partes[2]);

    if (dia == null || mes == null || ano == null || ano < 1900 || ano > 9999) {
      return null;
    }

    final data = DateTime(ano, mes, dia);

    if (data.day != dia || data.month != mes || data.year != ano) {
      return null;
    }

    return '${ano.toString().padLeft(4, '0')}-${mes.toString().padLeft(2, '0')}-${dia.toString().padLeft(2, '0')}';
  }

  Future<void> _carregar({bool reiniciar = false}) async {
    if (!mounted) return;

    final requisicao = ++_requisicao;

    setState(() {
      if (reiniciar) _pagina = 1;
      _carregando = true;
      _erro = null;
    });

    try {
      final inicio = _dataIso(_inicio.text);
      final fim = _dataIso(_fim.text);

      if ((_inicio.text.trim().isNotEmpty && inicio == null) ||
          (_fim.text.trim().isNotEmpty && fim == null)) {
        throw Exception('Informe datas válidas no formato DD/MM/AAAA.');
      }

      if (inicio != null && fim != null && inicio.compareTo(fim) > 0) {
        throw Exception('A data inicial deve ser anterior à data final.');
      }

      final resposta = await _api.get(
        '/admin/auditoria',
        queryParams: {
          'page': _pagina.toString(),
          'limit': _limite.toString(),
          'search': _busca.text.trim(),
          if (_tipo != null) 'tipo': _tipo!,
          if (_acao != null) 'acao': _acao!,
          if (_unidade != null) 'upaId': _unidade!,
          if (_resultado != null) 'resultado': _resultado!,
          if (_responsavel != null) 'responsavelId': _responsavel!,
          if (inicio != null) 'inicio': inicio,
          if (fim != null) 'fim': fim,
        },
      );

      if (!mounted || requisicao != _requisicao) return;

      if (resposta['success'] != true) {
        throw Exception('Não foi possível consultar a auditoria.');
      }

      final filtros = Map<String, dynamic>.from(resposta['filtros'] ?? {});

      setState(() {
        _registros = _lista(resposta['registros']);
        _estatisticas = Map<String, dynamic>.from(
          resposta['estatisticas'] ?? {},
        );
        _acoes = _lista(filtros['acoes']);
        _unidades = _lista(filtros['unidades']);
        _responsaveis = _lista(filtros['responsaveis']);
        _total = _int(resposta['total']);
        _paginas = _int(resposta['totalPages']);
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || requisicao != _requisicao) return;

      setState(() {
        _erro = e.toString().replaceFirst('Exception: ', '');
        _carregando = false;
      });
    }
  }

  void _limpar() {
    _debounce?.cancel();
    _busca.clear();
    _inicio.clear();
    _fim.clear();

    setState(() {
      _tipo = null;
      _acao = null;
      _unidade = null;
      _resultado = null;
      _responsavel = null;
    });

    _carregar(reiniciar: true);
  }

  String _tipoLabel(dynamic tipo) {
    switch (tipo) {
      case 'administrador':
        return 'Administrador';
      case 'enfermeira':
        return 'Enfermeira';
      default:
        return _texto(tipo);
    }
  }

  String _resultadoLabel(dynamic resultado) {
    switch (resultado) {
      case 'sucesso':
        return 'Sucesso';
      case 'falha':
        return 'Falha';
      case 'negado':
        return 'Acesso negado';
      default:
        return _texto(resultado);
    }
  }

  Color _resultadoCor(dynamic resultado) {
    switch (resultado) {
      case 'sucesso':
        return _success;
      case 'negado':
        return _warning;
      case 'falha':
        return _danger;
      default:
        return _secondary;
    }
  }

  IconData _acaoIcon(dynamic valor) {
    final acao = valor?.toString() ?? '';

    if (acao.startsWith('consultar')) return Icons.visibility_outlined;
    if (acao.startsWith('criar')) return Icons.add_circle_outline;
    if (acao.startsWith('excluir')) return Icons.delete_outline;
    if (acao.startsWith('atualizar')) return Icons.edit_outlined;
    if (acao.startsWith('corrigir')) return Icons.edit_note_rounded;
    if (acao.startsWith('registrar'))
      return Icons.assignment_turned_in_outlined;
    if (acao.startsWith('encerrar')) return Icons.check_circle_outline;
    if (acao.startsWith('alterar_senha')) return Icons.lock_outline;

    return Icons.history_rounded;
  }

  TextStyle _style({
    double size = 13,
    Color color = _primary,
    FontWeight weight = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: 1.4,
    );
  }

  BoxDecoration _decoracao({Color color = Colors.white, double radius = 18}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
    );
  }

  Widget _icone(IconData icon, Color color, {double size = 42}) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }

  Widget _tituloSecao(String titulo, String subtitulo, IconData icon) {
    return Row(
      children: [
        _icone(icon, _accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: _style(size: 17, weight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(subtitulo, style: _style(size: 12, color: _secondary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _botao(
    String titulo,
    IconData icon,
    VoidCallback? acao, {
    bool preenchido = false,
  }) {
    if (preenchido) {
      return FilledButton.icon(
        onPressed: acao,
        icon: Icon(icon, size: 17),
        label: Text(titulo),
        style: FilledButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: _style(size: 12, weight: FontWeight.w600),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: acao,
      icon: Icon(icon, size: 17),
      label: Text(titulo),
      style: OutlinedButton.styleFrom(
        foregroundColor: _accent,
        backgroundColor: Colors.white,
        side: const BorderSide(color: _border),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: _style(size: 12, weight: FontWeight.w600),
      ),
    );
  }

  Widget _cabecalho() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final titulo = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Auditoria', style: _style(size: 25, weight: FontWeight.w600)),
            const SizedBox(height: 5),
            Text(
              'Histórico de atividades realizadas no sistema.',
              style: _style(size: 12, color: _secondary),
            ),
          ],
        );

        final botao = _botao(
          'Atualizar',
          Icons.refresh_rounded,
          _carregando ? null : () => _carregar(),
        );

        if (constraints.maxWidth < 550) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titulo, const SizedBox(height: 16), botao],
          );
        }

        return Row(
          children: [
            Expanded(child: titulo),
            const SizedBox(width: 16),
            botao,
          ],
        );
      },
    );
  }

  Widget _indicador(String titulo, String chave, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _decoracao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(icon, color),
          const SizedBox(height: 16),
          Text(
            _estatisticas.containsKey(chave)
                ? _int(_estatisticas[chave]).toString()
                : '—',
            style: _style(size: 30, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(titulo, style: _style(size: 12, weight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _indicadores() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colunas = constraints.maxWidth >= 950
            ? 4
            : constraints.maxWidth >= 340
            ? 2
            : 1;

        final largura = (constraints.maxWidth - (colunas - 1) * 14) / colunas;

        final cards = [
          _indicador(
            'Total de atividades',
            'total',
            Icons.assignment_outlined,
            _accent,
          ),
          _indicador('Atividades hoje', 'hoje', Icons.today_outlined, _success),
          _indicador(
            'Ações administrativas',
            'administradores',
            Icons.admin_panel_settings_outlined,
            _purple,
          ),
          _indicador(
            'Ações das enfermeiras',
            'enfermeiras',
            Icons.medical_services_outlined,
            _warning,
          ),
        ];

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: cards
              .map((card) => SizedBox(width: largura, child: card))
              .toList(),
        );
      },
    );
  }

  InputDecoration _input(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: _style(size: 12, color: _secondary),
      prefixIcon: Icon(icon, size: 19, color: _accent),
      filled: true,
      fillColor: _surfaceSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _accent),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String? valor,
    Map<String, String> opcoes,
    ValueChanged<String?> alterar,
    IconData icon, {
    bool habilitado = true,
  }) {
    return DropdownButtonFormField<String>(
      value: opcoes.containsKey(valor) ? valor : '',
      isExpanded: true,
      dropdownColor: Colors.white,
      decoration: _input(label, icon),
      style: _style(size: 12),
      items: [
        const DropdownMenuItem(value: '', child: Text('Todos')),
        ...opcoes.entries.map(
          (e) => DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: habilitado
          ? (v) {
              alterar(v == null || v.isEmpty ? null : v);
              _carregar(reiniciar: true);
            }
          : null,
    );
  }

  Widget _filtros() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _decoracao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloSecao(
            'Filtros',
            'Localize atividades por responsável, unidade ou período.',
            Icons.filter_alt_outlined,
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _busca,
            style: _style(),
            decoration: _input(
              'Buscar atividade ou responsável',
              Icons.search_rounded,
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 400),
                () => _carregar(reiniciar: true),
              );
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final colunas = constraints.maxWidth >= 1050
                  ? 3
                  : constraints.maxWidth >= 600
                  ? 2
                  : 1;

              final largura =
                  (constraints.maxWidth - (colunas - 1) * 12) / colunas;

              final campos = <Widget>[
                _dropdown(
                  'Perfil',
                  _tipo,
                  const {
                    'administrador': 'Administrador',
                    'enfermeira': 'Enfermeira',
                  },
                  (v) => setState(() {
                    _tipo = v;
                    _responsavel = null;
                  }),
                  Icons.badge_outlined,
                ),
                _dropdown(
                  'Responsável',
                  _responsavel,
                  {
                    for (final r in _responsaveis)
                      if (r['tipo'] == _tipo)
                        r['id'].toString(): _texto(r['nome']),
                  },
                  (v) => setState(() => _responsavel = v),
                  Icons.person_outline,
                  habilitado: _tipo != null,
                ),
                _dropdown(
                  'Unidade',
                  _unidade,
                  {
                    for (final u in _unidades)
                      u['id'].toString(): _texto(u['nome']),
                  },
                  (v) => setState(() => _unidade = v),
                  Icons.local_hospital_outlined,
                ),
                _dropdown(
                  'Tipo de ação',
                  _acao,
                  {
                    for (final a in _acoes)
                      a['acao'].toString(): _texto(a['descricao']),
                  },
                  (v) => setState(() => _acao = v),
                  Icons.assignment_outlined,
                ),
                _dropdown(
                  'Resultado',
                  _resultado,
                  const {
                    'sucesso': 'Sucesso',
                    'falha': 'Falha',
                    'negado': 'Acesso negado',
                  },
                  (v) => setState(() => _resultado = v),
                  Icons.check_circle_outline,
                ),
                TextField(
                  controller: _inicio,
                  style: _style(),
                  keyboardType: TextInputType.datetime,
                  decoration: _input(
                    'Data inicial',
                    Icons.calendar_today_outlined,
                  ).copyWith(hintText: 'DD/MM/AAAA'),
                  onSubmitted: (_) => _carregar(reiniciar: true),
                ),
                TextField(
                  controller: _fim,
                  style: _style(),
                  keyboardType: TextInputType.datetime,
                  decoration: _input(
                    'Data final',
                    Icons.event_outlined,
                  ).copyWith(hintText: 'DD/MM/AAAA'),
                  onSubmitted: (_) => _carregar(reiniciar: true),
                ),
              ];

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: campos
                    .map((campo) => SizedBox(width: largura, child: campo))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _botao(
                'Aplicar filtros',
                Icons.filter_alt_outlined,
                () => _carregar(reiniciar: true),
                preenchido: true,
              ),
              _botao('Limpar filtros', Icons.filter_alt_off_outlined, _limpar),
            ],
          ),
        ],
      ),
    );
  }

  Widget _selo(dynamic resultado) {
    final cor = _resultadoCor(resultado);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: cor.withValues(alpha: 0.20)),
      ),
      child: Text(
        _resultadoLabel(resultado),
        style: _style(size: 11, color: cor, weight: FontWeight.w600),
      ),
    );
  }

  Widget _estadoVazio({bool erro = false}) {
    final cor = erro ? _danger : _accent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 35),
      decoration: _decoracao(color: _surfaceSoft),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.09),
                shape: BoxShape.circle,
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
                child: Icon(
                  erro ? Icons.error_outline : Icons.history_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            erro ? 'Não foi possível carregar' : 'Nenhuma atividade encontrada',
            textAlign: TextAlign.center,
            style: _style(size: 17, weight: FontWeight.w600),
          ),
          const SizedBox(height: 7),
          Text(
            erro
                ? (_erro ?? '')
                : 'Não há registros para os filtros selecionados.',
            textAlign: TextAlign.center,
            style: _style(color: _secondary),
          ),
          const SizedBox(height: 18),
          _botao(
            erro ? 'Tentar novamente' : 'Limpar filtros',
            erro ? Icons.refresh_rounded : Icons.filter_alt_off_outlined,
            erro ? () => _carregar() : _limpar,
          ),
        ],
      ),
    );
  }

  Widget _registro(Map<String, dynamic> registro) {
    final cor = _resultadoCor(registro['resultado']);

    final identificacao = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _icone(_acaoIcon(registro['acao']), cor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _texto(registro['descricao']),
                style: _style(weight: FontWeight.w600),
              ),
              const SizedBox(height: 5),
              Text(
                '${_texto(registro['responsavel_nome'])} · ${_tipoLabel(registro['responsavel_tipo'])}',
                style: _style(size: 12, color: _secondary),
              ),
              const SizedBox(height: 4),
              Text(
                _texto(registro['upa_nome'], 'Administração geral'),
                style: _style(size: 11, color: _secondary),
              ),
            ],
          ),
        ),
      ],
    );

    final detalhes = _botao(
      'Ver detalhes',
      Icons.visibility_outlined,
      () => _abrirDetalhes(registro),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracao(radius: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 800) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identificacao,
                const SizedBox(height: 15),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _selo(registro['resultado']),
                    Text(
                      _data(registro['data_hora']),
                      style: _style(size: 11, color: _secondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, child: detalhes),
              ],
            );
          }

          return Row(
            children: [
              Expanded(flex: 4, child: identificacao),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Text(
                  _data(registro['data_hora']),
                  style: _style(size: 12, color: _secondary),
                ),
              ),
              const SizedBox(width: 12),
              _selo(registro['resultado']),
              const SizedBox(width: 16),
              detalhes,
            ],
          );
        },
      ),
    );
  }

  Widget _paginacao() {
    final inicio = _total == 0 ? 0 : (_pagina - 1) * _limite + 1;
    final fim = _total == 0 ? 0 : inicio + _registros.length - 1;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      runSpacing: 12,
      children: [
        Text(
          'Mostrando $inicio–$fim de $_total registros',
          style: _style(size: 12, color: _secondary),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Página anterior',
              onPressed: _pagina > 1 && !_carregando
                  ? () {
                      setState(() => _pagina--);
                      _carregar();
                    }
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
              color: _accent,
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: _decoracao(color: _accentSoft, radius: 8),
              child: Text(
                '$_pagina / ${_paginas == 0 ? 1 : _paginas}',
                style: _style(
                  size: 12,
                  color: _accent,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próxima página',
              onPressed: _pagina < _paginas && !_carregando
                  ? () {
                      setState(() => _pagina++);
                      _carregar();
                    }
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
              color: _accent,
            ),
          ],
        ),
      ],
    );
  }

  Widget _historico() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _decoracao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloSecao(
            'Histórico de atividades',
            'Registros de auditoria disponíveis para consulta.',
            Icons.history_rounded,
          ),
          const SizedBox(height: 22),
          if (_carregando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: CircularProgressIndicator(
                  color: _accent,
                  strokeWidth: 2.5,
                ),
              ),
            )
          else if (_erro != null)
            _estadoVazio(erro: true)
          else if (_registros.isEmpty)
            _estadoVazio()
          else ...[
            for (final registro in _registros) ...[
              _registro(registro),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            _paginacao(),
          ],
        ],
      ),
    );
  }

  Widget _campoDetalhe(String titulo, String valor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _decoracao(color: _surfaceSoft, radius: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: _style(size: 11, color: _secondary)),
          const SizedBox(height: 5),
          SelectableText(valor, style: _style(weight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _abrirDetalhes(Map<String, dynamic> registro) async {
    await showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (modalContext) {
        final mobile = MediaQuery.sizeOf(modalContext).width < 600;

        final campos = [
          _campoDetalhe('Responsável', _texto(registro['responsavel_nome'])),
          _campoDetalhe('Perfil', _tipoLabel(registro['responsavel_tipo'])),
          _campoDetalhe(
            'Identificador do responsável',
            _texto(registro['responsavel_id']),
          ),
          _campoDetalhe(
            'Unidade',
            _texto(registro['upa_nome'], 'Administração geral'),
          ),
          _campoDetalhe('Data e horário', _data(registro['data_hora'])),
          _campoDetalhe(
            'Recurso',
            _texto(registro['entidade']).replaceAll('_', ' '),
          ),
          _campoDetalhe(
            'Identificador do recurso',
            _texto(registro['entidade_id'], 'Não associado'),
          ),
          _campoDetalhe('Identificador do registro', '#${registro['id']}'),
        ];

        return Dialog(
          backgroundColor: const Color(0xFFFFFDF9),
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(
            horizontal: mobile ? 12 : 24,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _border),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 700,
              maxHeight: MediaQuery.sizeOf(modalContext).height * 0.85,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: mobile ? 16 : 22,
                      vertical: 18,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: _border)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _accentSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.assignment_outlined,
                            color: _accent,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detalhes da atividade',
                                style: _style(
                                  size: mobile ? 16 : 18,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Registro de auditoria',
                                style: _style(size: 12, color: _secondary),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fechar',
                          onPressed: () => Navigator.of(modalContext).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: _secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(mobile ? 16 : 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: _decoracao(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _selo(registro['resultado']),
                                const SizedBox(height: 12),
                                Text(
                                  _texto(registro['descricao']),
                                  style: _style(
                                    size: 18,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final colunas = constraints.maxWidth >= 480
                                  ? 2
                                  : 1;
                              final largura =
                                  (constraints.maxWidth - (colunas - 1) * 12) /
                                  colunas;

                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: campos
                                    .map(
                                      (campo) => SizedBox(
                                        width: largura,
                                        child: campo,
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 768;

        return RefreshIndicator(
          color: _accent,
          onRefresh: () => _carregar(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: mobile ? 16 : 30,
              vertical: mobile ? 22 : 30,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _cabecalho(),
                    const SizedBox(height: 25),
                    _indicadores(),
                    const SizedBox(height: 20),
                    _filtros(),
                    const SizedBox(height: 20),
                    _historico(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/acompanhamento_service.dart';
import 'package:tabagismo_app/widgets/enfermeira/enfermeira_fichaPaciente_widget.dart';

class AcompanhamentosWidget extends StatefulWidget {
  const AcompanhamentosWidget({super.key});

  @override
  State<AcompanhamentosWidget> createState() => _AcompanhamentosWidgetState();
}

class _AcompanhamentosWidgetState extends State<AcompanhamentosWidget> {
  static const _accent = Color(0xFF426E8C);
  static const _border = Color(0xFFE4E0D6);
  static const _primary = Color(0xFF333333);
  static const _secondary = Color(0xFF667078);

  final _service = AcompanhamentoService();
  final _search = TextEditingController();

  static const _filtros = {
    '': 'Todos',
    'em_tratamento': 'Em tratamento',
    'pos_tratamento': 'Pós-tratamento',
    'encerrado': 'Encerrados',
    'interrompido': 'Interrompidos',
  };

  Map<String, dynamic> _contadores = {};
  List<Map<String, dynamic>> _pacientes = [];

  String _status = '';
  String? _erro;
  bool _carregando = true;
  int _pagina = 1;
  int _totalPaginas = 1;
  int _requestId = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  int _inteiro(dynamic valor) {
    return int.tryParse(valor?.toString() ?? '') ?? 0;
  }

  Color _cor(String status) {
    switch (status) {
      case 'em_tratamento':
        return const Color(0xFF2F7A63);
      case 'pos_tratamento':
        return const Color(0xFF8564A7);
      case 'encerrado':
        return _accent;
      case 'interrompido':
        return const Color(0xFF8F4A2C);
      default:
        return _accent;
    }
  }

  IconData _icone(String status) {
    switch (status) {
      case 'em_tratamento':
        return Icons.medical_services_outlined;
      case 'pos_tratamento':
        return Icons.favorite_border_rounded;
      case 'encerrado':
        return Icons.task_alt_rounded;
      case 'interrompido':
        return Icons.pause_circle_outline_rounded;
      default:
        return Icons.people_outline_rounded;
    }
  }

  String _situacao(String status) {
    if (status == 'encerrado') return 'Encerrado';
    if (status == 'interrompido') return 'Interrompido';
    return _filtros[status] ?? 'Não informado';
  }

  String _data(dynamic valor) {
    final texto = valor?.toString() ?? '';
    final data = DateTime.tryParse(texto);
    if (data == null) return 'Não informada';

    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  BoxDecoration _decoracao({Color cor = Colors.white}) {
    return BoxDecoration(
      color: cor,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _border),
    );
  }

  Future<void> _carregar({int pagina = 1}) async {
    final requestId = ++_requestId;

    setState(() {
      _carregando = true;
      _erro = null;
      _pacientes = [];
    });

    try {
      final respostas = await Future.wait([
        _service.listar(page: pagina, status: _status, search: _search.text),
        _service.contadores(),
      ]);

      if (!mounted || requestId != _requestId) return;

      final lista = respostas[0];
      final totalPaginas = _inteiro(lista['totalPages']);

      if (pagina > 1 && pagina > totalPaginas) {
        await _carregar(pagina: totalPaginas > 0 ? totalPaginas : 1);
        return;
      }

      setState(() {
        _pacientes = (lista['usuarios'] as List? ?? [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        _contadores = respostas[1];
        _pagina = pagina;
        _totalPaginas = totalPaginas > 0 ? totalPaginas : 1;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _carregando = false;
        _erro = 'Não foi possível carregar os acompanhamentos.';
        _contadores = {};
      });
    }
  }

  void _selecionar(String status) {
    if (_status == status) return;

    _debounce?.cancel();
    setState(() => _status = status);
    _carregar();
  }

  void _buscar(String valor) {
    _debounce?.cancel();
    _requestId++;

    setState(() {
      _carregando = true;
      _pacientes = [];
    });

    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _carregar();
    });
  }

  Future<void> _abrirFicha(Map<String, dynamic> paciente) async {
    final id = _inteiro(paciente['id']);
    if (id <= 0) return;

    await abrirFichaPaciente(
      context,
      usuarioId: id,
      usuarioNome: paciente['nome_completo']?.toString() ?? 'Paciente',
    );

    if (mounted) await _carregar(pagina: _pagina);
  }

  Widget _indicadores() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largura = constraints.maxWidth;
        final colunas = largura >= 1050
            ? 5
            : largura >= 480
            ? 2
            : 1;
        final tamanho = (largura - (colunas - 1) * 12) / colunas;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _filtros.entries.map((item) {
            final cor = _cor(item.key);
            final selecionado = _status == item.key;
            final chave = item.key.isEmpty ? 'total' : item.key;
            final valor = _contadores[chave];

            return SizedBox(
              width: tamanho,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                  side: BorderSide(
                    color: selecionado ? cor : _border,
                    width: selecionado ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: () => _selecionar(item.key),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cor.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(_icone(item.key), color: cor, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                valor == null ? '—' : '${_inteiro(valor)}',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 23,
                                  fontWeight: FontWeight.w600,
                                  color: _primary,
                                ),
                              ),
                              Text(
                                item.value,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  color: _secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _busca() {
    return TextField(
      controller: _search,
      onChanged: _buscar,
      maxLength: 150,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Buscar por nome ou e-mail...',
        prefixIcon: const Icon(Icons.search_rounded, color: _secondary),
        suffixIcon: _search.text.isNotEmpty
            ? IconButton(
                tooltip: 'Limpar busca',
                onPressed: () {
                  _search.clear();
                  _buscar('');
                },
                icon: const Icon(Icons.close_rounded),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _accent),
        ),
      ),
    );
  }

  Widget _paciente(Map<String, dynamic> paciente) {
    final status = paciente['status_acompanhamento']?.toString() ?? '';
    final cor = _cor(status);

    final identificacao = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.person_outline_rounded, color: cor, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                paciente['nome_completo']?.toString() ?? 'Paciente',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                paciente['email']?.toString() ?? 'E-mail não informado',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: _secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final situacao = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _situacao(status),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: cor,
        ),
      ),
    );

    final botao = OutlinedButton.icon(
      onPressed: () => _abrirFicha(paciente),
      icon: const Icon(Icons.assignment_ind_outlined, size: 18),
      label: const Text('Ver ficha do paciente'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _accent,
        side: const BorderSide(color: _accent),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: _decoracao(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final mobile = constraints.maxWidth < 680;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (mobile) ...[
                identificacao,
                const SizedBox(height: 14),
                situacao,
              ] else
                Row(
                  children: [
                    Expanded(child: identificacao),
                    const SizedBox(width: 12),
                    situacao,
                    const SizedBox(width: 14),
                    botao,
                  ],
                ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: _border),
              const SizedBox(height: 12),
              Wrap(
                spacing: 24,
                runSpacing: 12,
                children: [
                  _informacao(
                    'Turma de origem',
                    paciente['turma_horario']?.toString() ?? 'Não informada',
                  ),
                  _informacao(
                    'Início do vínculo',
                    _data(paciente['data_inicio']),
                  ),
                  if (paciente['data_inicio_pos_tratamento'] != null)
                    _informacao(
                      'Início do pós-tratamento',
                      _data(paciente['data_inicio_pos_tratamento']),
                    ),
                  if (paciente['data_encerramento'] != null)
                    _informacao(
                      'Encerramento',
                      _data(paciente['data_encerramento']),
                    ),
                ],
              ),
              if (mobile) ...[
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: botao),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _informacao(String titulo, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            color: _secondary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          valor,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _primary,
          ),
        ),
      ],
    );
  }

  Widget _estadoVazio() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 45),
      decoration: _decoracao(),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFE1EDF6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.person_search_outlined,
              color: _accent,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _erro ?? 'Nenhum paciente encontrado',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _erro != null
                ? 'Tente carregar os dados novamente.'
                : 'Não há acompanhamentos para os filtros selecionados.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: _secondary,
            ),
          ),
          if (_erro != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _carregar(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _paginacao() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Página anterior',
          onPressed: _pagina > 1 && !_carregando
              ? () => _carregar(pagina: _pagina - 1)
              : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text(
          '$_pagina de $_totalPaginas',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _accent,
          ),
        ),
        IconButton(
          tooltip: 'Próxima página',
          onPressed: _pagina < _totalPaginas && !_carregando
              ? () => _carregar(pagina: _pagina + 1)
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 700;

    return RefreshIndicator(
      onRefresh: () => _carregar(pagina: _pagina),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: width < 400 ? 12 : (mobile ? 16 : 28),
          vertical: mobile ? 20 : 28,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GERENCIAMENTO DE PARTICIPANTES',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.7,
                    color: _accent,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Acompanhamentos',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: mobile ? 30 : 42,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.2,
                    color: _primary,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Gerencie os v\u00ednculos assistenciais dos pacientes da unidade.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.6,
                    color: _secondary,
                  ),
                ),
                const SizedBox(height: 26),
                _indicadores(),
                const SizedBox(height: 20),
                _busca(),
                const SizedBox(height: 20),
                if (_carregando)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 45),
                    child: Center(
                      child: CircularProgressIndicator(color: _accent),
                    ),
                  )
                else if (_pacientes.isEmpty)
                  _estadoVazio()
                else ...[
                  ..._pacientes.map(_paciente),
                  const SizedBox(height: 10),
                  _paginacao(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

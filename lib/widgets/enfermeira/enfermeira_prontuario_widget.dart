import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tabagismo_app/services/prontuario_service.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

const _azul = Color(0xFF426E8C);
const _verde = Color(0xFF2F7A63);
const _borda = Color(0xFFE4E0D6);
const _fundo = Color(0xFFFFFDF9);
const _suave = Color(0xFFF7F8FA);
const _texto = Color(0xFF333333);
const _secundario = Color(0xFF667078);

const _tipos = {
  'avaliacao_inicial': 'Avaliação inicial',
  'acompanhamento': 'Acompanhamento',
  'atendimento_individual': 'Atendimento individual',
  'encerramento': 'Encerramento',
  'pos_tratamento': 'Pós-tratamento',
};

const _situacoes = {
  'fumando': 'Fumando',
  'reduzindo': 'Reduzindo o consumo',
  'sem_fumar': 'Sem fumar',
  'recaida': 'Recaída',
  'nao_informado': 'Não informado',
};

int? _inteiro(dynamic valor) => int.tryParse('$valor');

String _valor(dynamic valor) {
  final texto = valor?.toString().trim() ?? '';
  return texto.isEmpty ? 'Não informado' : texto;
}

String _data(dynamic valor) {
  final data = DateTime.tryParse('${valor ?? ''}');
  if (data == null) return 'Não informado';
  return '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';
}

String _iso(DateTime data) {
  return '${data.year}-${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';
}

Color _corSituacao(dynamic valor) {
  switch (valor) {
    case 'sem_fumar':
      return _verde;
    case 'reduzindo':
      return const Color(0xFF986B29);
    case 'fumando':
    case 'recaida':
      return const Color(0xFFB85D53);
    default:
      return _azul;
  }
}

ButtonStyle _botao(Color cor) => FilledButton.styleFrom(
  backgroundColor: cor,
  foregroundColor: Colors.white,
  elevation: 0,
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  textStyle: const TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w600,
  ),
);

class EnfermeiraProntuarioWidget extends StatefulWidget {
  final int usuarioId;

  const EnfermeiraProntuarioWidget({super.key, required this.usuarioId});

  @override
  State<EnfermeiraProntuarioWidget> createState() =>
      _EnfermeiraProntuarioWidgetState();
}

class _EnfermeiraProntuarioWidgetState
    extends State<EnfermeiraProntuarioWidget> {
  final _service = ProntuarioService();

  bool _loading = true;
  String? _erro;

  List<Map<String, dynamic>> _registros = [];
  List<Map<String, dynamic>> _matriculas = [];
  List<Map<String, dynamic>> _acompanhamentos = [];

  List<Map<String, dynamic>> get _vinculosAtivos {
    return _acompanhamentos.where((item) {
      final status = item['status'];

      if ((_inteiro(item['id']) ?? 0) <= 0 ||
          item['data_encerramento'] != null) {
        return false;
      }

      if (status == 'pos_tratamento') return true;

      return status == 'em_tratamento' &&
          (_inteiro(item['matricula_id']) ?? 0) > 0 &&
          _matriculas.any(
            (matricula) =>
                _inteiro(matricula['id']) == _inteiro(item['matricula_id']),
          );
    }).toList();
  }

  bool get _podeRegistrar => _vinculosAtivos.length == 1;

  String get _mensagemBloqueio {
    if (_vinculosAtivos.length > 1) {
      return 'Existem múltiplos vínculos ativos. A situação assistencial precisa ser regularizada antes de registrar um atendimento.';
    }

    return 'Não existe um vínculo assistencial ativo e válido para novos atendimentos nesta unidade.';
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _erro = null;
    });

    try {
      final resposta = await _service.listar(widget.usuarioId);

      if (resposta['success'] != true) {
        throw Exception('Não foi possível consultar o prontuário.');
      }

      final registros = List<Map<String, dynamic>>.from(
        resposta['registros'] ?? [],
      );

      final matriculas = List<Map<String, dynamic>>.from(
        resposta['matriculas'] ?? [],
      );

      if (!mounted) return;

      setState(() {
        _registros = registros;
        _matriculas = matriculas;
        _acompanhamentos = List<Map<String, dynamic>>.from(
          resposta['acompanhamentos'] ?? [],
        );
        _loading = false;
      });
    } catch (erro) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível concluir a operação.';
        _loading = false;
      });
    }
  }

  bool _corrigido(Map<String, dynamic> registro) {
    return registro['possui_correcao'] == true ||
        '${registro['possui_correcao']}' == '1' ||
        _registros.any(
          (item) =>
              _inteiro(item['registro_anterior_id']) ==
              _inteiro(registro['id']),
        );
  }

  Future<void> _abrirFormulario({Map<String, dynamic>? registro}) async {
    if (registro == null && !_podeRegistrar) return;
    final resultado = await showBlurDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RegistroModal(
        usuarioId: widget.usuarioId,
        acompanhamento: registro == null ? _vinculosAtivos.single : null,
        registro: registro,
      ),
    );

    if (!mounted || resultado != true) return;

    await _carregar();
  }

  Future<void> _abrirDetalhes(Map<String, dynamic> registro) async {
    final corrigir = await showBlurDialog<bool>(
      context: context,
      builder: (_) =>
          _DetalhesModal(registro: registro, corrigido: _corrigido(registro)),
    );

    if (!mounted || corrigir != true) return;

    await _abrirFormulario(registro: registro);
  }

  Widget _icone(IconData icone, Color cor) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icone, color: Colors.white, size: 22),
    );
  }

  Widget _indicador(String titulo, String valor, IconData icone, Color cor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color.alphaBlend(cor.withOpacity(0.08), Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withOpacity(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(icone, cor),
          const SizedBox(height: 16),
          Text(
            valor,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              color: cor,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: _secundario,
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadoVazio({
    required IconData icone,
    required String titulo,
    required String descricao,
    required String acao,
    required VoidCallback? onPressed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      decoration: BoxDecoration(
        color: _azul.withOpacity(0.025),
        border: Border.all(color: _azul.withOpacity(0.12)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _azul.withOpacity(0.07),
            ),
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _azul.withOpacity(0.12),
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: _azul,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: Colors.white, size: 26),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _texto,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Text(
              descricao,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                height: 1.6,
                color: _secundario,
              ),
            ),
          ),
          if (onPressed != null) ...[
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(_erro == null ? Icons.add : Icons.refresh, size: 19),
              label: Text(acao),
              style: _botao(_erro == null ? _verde : _azul),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cardRegistro(Map<String, dynamic> registro) {
    final cor = _corSituacao(registro['situacao_tabagismo']);
    final corrigido = _corrigido(registro);
    final correcao = registro['registro_anterior_id'] != null;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _borda),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirDetalhes(registro),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _icone(Icons.assignment_outlined, _azul),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tipos[registro['tipo_atendimento']] ?? 'Atendimento',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _texto,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_data(registro['data_atendimento'])} · '
                          '${_valor(registro['enfermeiro_nome'])}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: _secundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _azul),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _selo(
                    _situacoes[registro['situacao_tabagismo']] ??
                        'Não informado',
                    cor,
                  ),
                  if (registro['tipo_atendimento'] == 'pos_tratamento')
                    _selo('Pós-tratamento', const Color(0xFF8564A7)),
                  if (corrigido) _selo('Versão anterior', _secundario),
                  if (correcao) _selo('Correção', _azul),
                  if (registro['cigarros_por_dia'] != null)
                    _selo(
                      '${registro['cigarros_por_dia']} cigarros/dia',
                      _azul,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _valor(registro['observacoes']),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.6,
                  color: _secundario,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _abrirDetalhes(registro),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Ver detalhes'),
                  style: TextButton.styleFrom(foregroundColor: _azul),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumoVinculo() {
    final vinculo = _podeRegistrar ? _vinculosAtivos.single : null;
    final posTratamento = vinculo?['status'] == 'pos_tratamento';

    final cor = vinculo == null
        ? _secundario
        : posTratamento
        ? const Color(0xFF8564A7)
        : _verde;

    final titulo = vinculo == null
        ? 'Prontuário sem vínculo ativo válido'
        : posTratamento
        ? 'Pós-tratamento'
        : 'Em tratamento';

    final descricao = vinculo == null
        ? _mensagemBloqueio
        : posTratamento
        ? 'Novos atendimentos serão vinculados ao pós-tratamento, independentemente da conclusão da turma.'
        : 'Novos atendimentos serão vinculados ao tratamento atual.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.06),
        border: Border.all(color: cor.withOpacity(0.18)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(
            vinculo == null
                ? Icons.lock_outline_rounded
                : Icons.medical_services_outlined,
            cor,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  descricao,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.6,
                    color: _secundario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: cor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator(color: _azul)),
      );
    }

    if (_erro != null) {
      return _estadoVazio(
        icone: Icons.error_outline_rounded,
        titulo: 'Não foi possível carregar o prontuário',
        descricao: _erro!,
        acao: 'Tentar novamente',
        onPressed: _carregar,
      );
    }

    final atuais = _registros
        .where((registro) => !_corrigido(registro))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final primeiro = _indicador(
              'Atendimentos registrados',
              '${atuais.length}',
              Icons.assignment_turned_in_outlined,
              _azul,
            );

            final segundo = _indicador(
              'Último atendimento',
              atuais.isEmpty
                  ? 'Nenhum'
                  : _data(atuais.first['data_atendimento']),
              Icons.calendar_today_outlined,
              _verde,
            );

            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [primeiro, const SizedBox(height: 14), segundo],
              );
            }

            return Row(
              children: [
                Expanded(child: primeiro),
                const SizedBox(width: 14),
                Expanded(child: segundo),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        _resumoVinculo(),
        const SizedBox(height: 24),
        if (_registros.isEmpty)
          _estadoVazio(
            icone: Icons.assignment_outlined,
            titulo: 'Nenhum atendimento registrado',
            descricao:
                'Os registros de acompanhamento deste paciente '
                'serão apresentados aqui.',
            acao: 'Registrar atendimento',
            onPressed: _podeRegistrar ? () => _abrirFormulario() : null,
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              const Text(
                'Histórico de atendimentos',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _texto,
                ),
              ),
              if (_podeRegistrar)
                FilledButton.icon(
                  onPressed: () => _abrirFormulario(),
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Registrar atendimento'),
                  style: _botao(_verde),
                ),
            ],
          ),
          const SizedBox(height: 18),
          for (final registro in _registros)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _cardRegistro(registro),
            ),
        ],
      ],
    );
  }
}

class _RegistroModal extends StatefulWidget {
  final int usuarioId;
  final Map<String, dynamic>? acompanhamento;
  final Map<String, dynamic>? registro;

  const _RegistroModal({
    required this.usuarioId,
    required this.acompanhamento,
    this.registro,
  });

  @override
  State<_RegistroModal> createState() => _RegistroModalState();
}

class _RegistroModalState extends State<_RegistroModal> {
  final _form = GlobalKey<FormState>();
  final _service = ProntuarioService();

  final _dataController = TextEditingController();
  final _cigarros = TextEditingController();
  final _sintomas = TextEditingController();
  final _observacoes = TextEditingController();
  final _orientacoes = TextEditingController();
  final _encaminhamentos = TextEditingController();
  final _motivo = TextEditingController();

  DateTime _dia = DateTime.now();
  String _tipo = 'acompanhamento';
  String _situacao = 'nao_informado';
  int? _matriculaId;
  int? _acompanhamentoId;

  bool get _posTratamento =>
      widget.acompanhamento?['status'] == 'pos_tratamento';

  Map<String, String> get _tiposPermitidos {
    if (_corrigindo) return _tipos;

    if (_posTratamento) {
      return const {'pos_tratamento': 'Pós-tratamento'};
    }

    return Map<String, String>.from(_tipos)..remove('pos_tratamento');
  }

  bool _salvando = false;
  String? _erro;

  bool get _corrigindo => widget.registro != null;

  @override
  void initState() {
    super.initState();

    _acompanhamentoId = _inteiro(widget.acompanhamento?['id']);
    _matriculaId = _inteiro(widget.acompanhamento?['matricula_id']);

    if (_posTratamento) {
      _tipo = 'pos_tratamento';
    }

    _dataController.text = _data(_iso(_dia));

    final registro = widget.registro;
    if (registro == null) return;

    _dia =
        DateTime.tryParse('${registro['data_atendimento']}') ?? DateTime.now();

    _dataController.text = _data(_iso(_dia));

    _tipo = registro['tipo_atendimento'] ?? 'acompanhamento';
    _situacao = registro['situacao_tabagismo'] ?? 'nao_informado';

    _cigarros.text = registro['cigarros_por_dia']?.toString() ?? '';
    _sintomas.text = registro['sintomas']?.toString() ?? '';
    _observacoes.text = registro['observacoes']?.toString() ?? '';
    _orientacoes.text = registro['orientacoes']?.toString() ?? '';
    _encaminhamentos.text = registro['encaminhamentos']?.toString() ?? '';
  }

  @override
  void dispose() {
    _dataController.dispose();
    _cigarros.dispose();
    _sintomas.dispose();
    _observacoes.dispose();
    _orientacoes.dispose();
    _encaminhamentos.dispose();
    _motivo.dispose();
    super.dispose();
  }

  DateTime? _interpretarData(String valor) {
    final partes = valor.split('/');

    if (partes.length != 3 ||
        partes[0].length != 2 ||
        partes[1].length != 2 ||
        partes[2].length != 4) {
      return null;
    }

    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final ano = int.tryParse(partes[2]);

    if (dia == null || mes == null || ano == null || ano < 1900) {
      return null;
    }

    final data = DateTime(ano, mes, dia);

    if (data.day != dia || data.month != mes || data.year != ano) {
      return null;
    }

    return data;
  }

  bool get _podeSalvar {
    if (_salvando || _observacoes.text.trim().isEmpty) return false;

    if (_corrigindo && _motivo.text.trim().isEmpty) return false;

    if (!_corrigindo) {
      if (_interpretarData(_dataController.text) == null ||
          _acompanhamentoId == null ||
          !_tiposPermitidos.containsKey(_tipo) ||
          (!_posTratamento && _matriculaId == null)) {
        return false;
      }
    }

    if (_cigarros.text.isNotEmpty) {
      final numero = int.tryParse(_cigarros.text);

      if (numero == null ||
          numero < 0 ||
          numero > 2147483647 ||
          (_situacao == 'sem_fumar' && numero > 0)) {
        return false;
      }
    }

    return true;
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;

    if (!_corrigindo) {
      final data = _interpretarData(_dataController.text);

      if (data == null) return;

      _dia = data;
    }

    if (!_corrigindo &&
        (_acompanhamentoId == null ||
            !_tiposPermitidos.containsKey(_tipo) ||
            (!_posTratamento && _matriculaId == null))) {
      setState(() => _erro = 'Vínculo assistencial inválido.');
      return;
    }

    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      final consumo = int.tryParse(_cigarros.text);

      final Map<String, dynamic> resposta;

      if (_corrigindo) {
        resposta = await _service.corrigir(
          registroId: _inteiro(widget.registro!['id'])!,
          situacaoTabagismo: _situacao,
          observacoes: _observacoes.text,
          motivoCorrecao: _motivo.text,
          cigarrosPorDia: consumo,
          sintomas: _sintomas.text,
          orientacoes: _orientacoes.text,
          encaminhamentos: _encaminhamentos.text,
        );
      } else {
        resposta = await _service.criar(
          usuarioId: widget.usuarioId,
          dataAtendimento: _iso(_dia),
          tipoAtendimento: _tipo,
          situacaoTabagismo: _situacao,
          observacoes: _observacoes.text,
          acompanhamentoId: _acompanhamentoId,
          matriculaId: _posTratamento ? null : _matriculaId,
          cigarrosPorDia: consumo,
          sintomas: _sintomas.text,
          orientacoes: _orientacoes.text,
          encaminhamentos: _encaminhamentos.text,
        );
      }

      if (resposta['success'] != true) {
        throw Exception(
          resposta['error'] ?? 'Não foi possível salvar o atendimento.',
        );
      }

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (erro) {
      if (!mounted) return;

      setState(() {
        _salvando = false;
        _erro = 'Não foi possível concluir a operação.';
      });
    }
  }

  InputDecoration _decoracao(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _borda),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _azul, width: 1.5),
      ),
    );
  }

  Widget _titulo(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      child: Text(
        titulo,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: _texto,
        ),
      ),
    );
  }

  Widget _campo(
    String titulo,
    TextEditingController controller, {
    bool obrigatorio = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_salvando,
        minLines: 3,
        maxLines: 6,
        maxLength: 10000,
        decoration: _decoracao(
          obrigatorio ? '$titulo *' : titulo,
        ).copyWith(counterText: ''),
        validator: (valor) {
          if (obrigatorio && (valor ?? '').trim().isEmpty) {
            return 'Preenchimento obrigatório.';
          }
          return null;
        },
      ),
    );
  }

  Widget _selecao(
    String titulo,
    String valor,
    Map<String, String> opcoes,
    ValueChanged<String?>? onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: valor,
        isExpanded: true,
        decoration: _decoracao(titulo),
        items: opcoes.entries.map((item) {
          return DropdownMenuItem(value: item.key, child: Text(item.value));
        }).toList(),
        onChanged: _salvando ? null : onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: Dialog(
        backgroundColor: _fundo,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 720,
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Column(
            children: [
              _CabecalhoModal(
                titulo: _corrigindo
                    ? 'Corrigir atendimento'
                    : 'Registrar atendimento',
                icone: _corrigindo
                    ? Icons.edit_note_rounded
                    : Icons.assignment_outlined,
                onClose: _salvando
                    ? null
                    : () => Navigator.of(context, rootNavigator: true).pop(),
              ),
              const Divider(height: 1, color: _borda),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    onChanged: () => setState(() {}),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _titulo('Identificação do atendimento'),
                        TextFormField(
                          controller: _dataController,
                          enabled: !_corrigindo && !_salvando,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(8),
                            _DataAtendimentoFormatter(),
                          ],
                          decoration: _decoracao('Data do atendimento *')
                              .copyWith(
                                hintText: 'DD/MM/AAAA',
                                suffixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                  color: _azul,
                                  size: 19,
                                ),
                              ),
                          validator: (valor) {
                            if ((valor ?? '').trim().isEmpty) {
                              return 'Informe a data do atendimento.';
                            }

                            final data = _interpretarData(valor!);

                            if (data == null) {
                              return 'Informe uma data válida.';
                            }

                            final agora = DateTime.now();
                            final hoje = DateTime(
                              agora.year,
                              agora.month,
                              agora.day,
                            );

                            if (data.isAfter(hoje)) {
                              return 'A data não pode ser futura.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _selecao(
                          'Tipo de atendimento',
                          _tipo,
                          _tiposPermitidos,
                          _corrigindo || _posTratamento
                              ? null
                              : (valor) {
                                  if (valor != null) {
                                    setState(() => _tipo = valor);
                                  }
                                },
                        ),
                        if (!_corrigindo)
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _suave,
                              border: Border.all(color: _borda),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _posTratamento
                                      ? 'Vínculo de pós-tratamento'
                                      : 'Vínculo de tratamento',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _texto,
                                  ),
                                ),
                                if (!_posTratamento &&
                                    _matriculaId != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Matrícula nº $_matriculaId',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: _secundario,
                                    ),
                                  ),
                                ],
                                if (_posTratamento) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Início do pós-tratamento: ${_data(widget.acompanhamento?['data_inicio_pos_tratamento'])}',
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      color: _secundario,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        const Divider(color: _borda),
                        _titulo('Situação do paciente'),
                        _selecao(
                          'Situação do tabagismo',
                          _situacao,
                          _situacoes,
                          (valor) {
                            if (valor == null) return;
                            setState(() {
                              _situacao = valor;
                              if (valor == 'sem_fumar') {
                                _cigarros.text = '0';
                              }
                            });
                          },
                        ),
                        TextFormField(
                          controller: _cigarros,
                          enabled: !_salvando && _situacao != 'sem_fumar',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _decoracao('Cigarros por dia'),
                          validator: (valor) {
                            if ((valor ?? '').isEmpty) return null;
                            final numero = int.tryParse(valor!);
                            if (numero == null ||
                                numero < 0 ||
                                numero > 2147483647) {
                              return 'Informe um consumo válido.';
                            }
                            if (_situacao == 'sem_fumar' && numero > 0) {
                              return 'O consumo deve ser zero.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        const Divider(color: _borda),
                        _titulo('Registro do acompanhamento'),
                        _campo('Sintomas', _sintomas),
                        _campo('Observações', _observacoes, obrigatorio: true),
                        _campo('Orientações', _orientacoes),
                        _campo('Encaminhamentos', _encaminhamentos),
                        if (_corrigindo)
                          _campo(
                            'Motivo da correção',
                            _motivo,
                            obrigatorio: true,
                          ),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: _azul,
                                size: 21,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'A autoria será registrada automaticamente. '
                                  'Eventuais correções preservarão o registro original.',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    height: 1.5,
                                    color: _azul,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_erro != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            _erro!,
                            style: const TextStyle(
                              color: Color(0xFFB85D53),
                              fontFamily: 'Inter',
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: _borda),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _salvando
                            ? null
                            : () => Navigator.of(
                                context,
                                rootNavigator: true,
                              ).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _secundario,
                          padding: const EdgeInsets.all(15),
                          side: const BorderSide(color: _borda),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _podeSalvar ? _salvar : null,
                        style: _botao(_verde).copyWith(
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.disabled)
                                ? const Color(0xFFE0E0E0)
                                : _verde,
                          ),
                          foregroundColor: const WidgetStatePropertyAll(
                            Colors.white,
                          ),
                          iconColor: const WidgetStatePropertyAll(Colors.white),
                        ),
                        icon: _salvando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _corrigindo
                                    ? Icons.save_outlined
                                    : Icons.add_rounded,
                                size: 20,
                              ),
                        label: Text(
                          _salvando
                              ? 'Salvando...'
                              : _corrigindo
                              ? 'Salvar correção'
                              : 'Registrar',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CabecalhoModal extends StatelessWidget {
  final String titulo;
  final IconData icone;
  final VoidCallback? onClose;

  const _CabecalhoModal({
    required this.titulo,
    required this.icone,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _azul,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: Colors.white, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
                color: _texto,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, color: _secundario),
          ),
        ],
      ),
    );
  }
}

class _DetalhesModal extends StatelessWidget {
  final Map<String, dynamic> registro;
  final bool corrigido;

  const _DetalhesModal({required this.registro, required this.corrigido});

  Widget _campo(String titulo, dynamic valor) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _suave,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _secundario,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            _valor(valor),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.6,
              color: _texto,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _fundo,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          children: [
            _CabecalhoModal(
              titulo: 'Detalhes do atendimento',
              icone: Icons.assignment_outlined,
              onClose: () => Navigator.of(context, rootNavigator: true).pop(),
            ),
            const Divider(height: 1, color: _borda),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (corrigido)
                      _campo(
                        'Histórico de correções',
                        'Este registro possui uma versão posterior.',
                      ),
                    _campo('Registro', '#${registro['id']}'),
                    _campo(
                      'Data do atendimento',
                      _data(registro['data_atendimento']),
                    ),
                    _campo(
                      'Tipo de atendimento',
                      _tipos[registro['tipo_atendimento']],
                    ),
                    _campo(
                      'Profissional responsável',
                      registro['enfermeiro_nome'],
                    ),
                    _campo('Unidade', registro['upa_nome']),
                    if (registro['tipo_atendimento'] != 'pos_tratamento')
                      _campo('Turma', registro['turma_horario']),
                    if (registro['numero_aula'] != null)
                      _campo('Aula', registro['numero_aula']),
                    _campo(
                      'Situação do tabagismo',
                      _situacoes[registro['situacao_tabagismo']],
                    ),
                    _campo('Cigarros por dia', registro['cigarros_por_dia']),
                    _campo('Sintomas', registro['sintomas']),
                    _campo('Observações', registro['observacoes']),
                    _campo('Orientações', registro['orientacoes']),
                    _campo('Encaminhamentos', registro['encaminhamentos']),
                    if (registro['registro_anterior_id'] != null) ...[
                      _campo(
                        'Registro anterior',
                        '#${registro['registro_anterior_id']}',
                      ),
                      _campo('Motivo da correção', registro['motivo_correcao']),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: _borda),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _secundario,
                        padding: const EdgeInsets.all(15),
                      ),
                      child: const Text('Fechar'),
                    ),
                  ),
                  if (!corrigido) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(
                          context,
                          rootNavigator: true,
                        ).pop(true),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Corrigir registro'),
                        style: _botao(_azul),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DataAtendimentoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();

    for (var i = 0; i < digitos.length && i < 8; i++) {
      if (i == 2 || i == 4) {
        buffer.write('/');
      }

      buffer.write(digitos[i]);
    }

    final texto = buffer.toString();

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

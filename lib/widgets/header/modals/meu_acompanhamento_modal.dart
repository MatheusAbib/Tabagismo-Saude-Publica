import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/prontuario_service.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

const _azul = Color(0xFF426E8C);
const _verde = Color(0xFF2F7A63);
const _borda = Color(0xFFE4E0D6);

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

bool _corrigido(Map<String, dynamic> registro) {
  final valor = registro['possui_correcao'];
  return valor == true || valor.toString() == '1';
}

Color _corSituacao(dynamic situacao) {
  switch (situacao) {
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

TextStyle _estilo(
  double tamanho, {
  Color cor = _texto,
  FontWeight peso = FontWeight.w400,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: tamanho,
    color: cor,
    fontWeight: peso,
    height: 1.5,
  );
}

ButtonStyle _botao(Color cor) {
  return FilledButton.styleFrom(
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
}

class MeuAcompanhamentoModal extends StatefulWidget {
  const MeuAcompanhamentoModal({super.key});

  static Future<void> show(BuildContext context) async {
    await showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const MeuAcompanhamentoModal(),
    );
  }

  @override
  State<MeuAcompanhamentoModal> createState() => _MeuAcompanhamentoModalState();
}

class _MeuAcompanhamentoModalState extends State<MeuAcompanhamentoModal> {
  final _service = ProntuarioService();

  bool _carregando = true;
  bool _erro = false;
  bool _mostrarAnteriores = false;

  List<Map<String, dynamic>> _registros = [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = false;
      _registros = [];
    });

    try {
      final resposta = await _service.listarMeuProntuario();

      if (resposta['success'] != true || resposta['registros'] is! List) {
        throw StateError('Resposta inválida');
      }

      final registros = List<Map<String, dynamic>>.from(
        resposta['registros'] as List,
      );

      if (!mounted) return;

      setState(() {
        _registros = registros;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = true;
        _carregando = false;
      });
    }
  }

  List<Map<String, dynamic>> get _vigentes =>
      _registros.where((r) => !_corrigido(r)).toList();

  List<Map<String, dynamic>> get _anteriores =>
      _registros.where(_corrigido).toList();

  Future<void> _abrirDetalhes(Map<String, dynamic> registro) async {
    await showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _DetalhesAtendimento(registro: registro),
    );
  }

  Widget _indicador(String titulo, String valor, IconData icone, Color cor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: cor, size: 24),
          const SizedBox(height: 12),
          Text(
            valor,
            style: _estilo(24, cor: cor, peso: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(titulo, style: _estilo(12, cor: cor)),
        ],
      ),
    );
  }

  Widget _indicadores() {
    final ultimo = _vigentes.isEmpty
        ? 'Não informado'
        : _data(_vigentes.first['data_atendimento']);

    final total = _indicador(
      'Atendimentos realizados',
      '${_vigentes.length}',
      Icons.assignment_turned_in_outlined,
      _azul,
    );

    final data = _indicador(
      'Último atendimento',
      ultimo,
      Icons.calendar_month_outlined,
      _verde,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 440) {
          return Column(children: [total, const SizedBox(height: 12), data]);
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: total),
            const SizedBox(width: 12),
            Expanded(child: data),
          ],
        );
      },
    );
  }

  Widget _estado({
    required IconData icone,
    required String titulo,
    required String descricao,
    Color cor = _azul,
    bool tentarNovamente = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: _suave,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borda),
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
              color: cor.withValues(alpha: 0.07),
            ),
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cor.withValues(alpha: 0.12),
              ),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cor),
                child: Icon(icone, color: Colors.white, size: 27),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: _estilo(18, peso: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Text(
              descricao,
              textAlign: TextAlign.center,
              style: _estilo(13, cor: _secundario),
            ),
          ),
          if (tentarNovamente) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _carregar,
              style: _botao(_azul),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _etiqueta(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        texto,
        style: _estilo(11, cor: cor, peso: FontWeight.w600),
      ),
    );
  }

  Widget _informacao(IconData icone, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: _secundario, size: 17),
        const SizedBox(width: 8),
        Expanded(
          child: Text(texto, style: _estilo(12, cor: _secundario)),
        ),
      ],
    );
  }

  Widget _card(Map<String, dynamic> registro) {
    final situacao = registro['situacao_tabagismo'];
    final anterior = _corrigido(registro);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tipos[registro['tipo_atendimento']] ?? 'Atendimento',
            style: _estilo(16, peso: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            _data(registro['data_atendimento']),
            style: _estilo(12, cor: _secundario),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _etiqueta(
                _situacoes[situacao] ?? 'Não informado',
                _corSituacao(situacao),
              ),
              if (anterior)
                _etiqueta('Versão anterior', _secundario)
              else if (registro['registro_anterior_id'] != null)
                _etiqueta('Registro atualizado', _azul),
            ],
          ),
          const SizedBox(height: 16),
          _informacao(
            Icons.local_hospital_outlined,
            _valor(registro['upa_nome']),
          ),
          const SizedBox(height: 8),
          _informacao(
            Icons.person_outline,
            _valor(registro['enfermeiro_nome']),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _borda),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _abrirDetalhes(registro),
              style: _botao(_azul),
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text('Ver detalhes'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _conteudo() {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(
          child: CircularProgressIndicator(color: _azul, strokeWidth: 3),
        ),
      );
    }

    if (_erro) {
      return _estado(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar',
        descricao: 'Não conseguimos consultar seu histórico de atendimentos.',
        cor: const Color(0xFFB85D53),
        tentarNovamente: true,
      );
    }

    if (_registros.isEmpty) {
      return _estado(
        icone: Icons.assignment_outlined,
        titulo: 'Nenhum atendimento registrado',
        descricao:
            'Seu histórico será disponibilizado conforme os profissionais registrarem seus atendimentos.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _indicadores(),
        const SizedBox(height: 24),
        Text(
          'Histórico de atendimentos',
          style: _estilo(18, peso: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        ..._vigentes.map(_card),
        if (_anteriores.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: _suave,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borda),
            ),
            child: SwitchListTile(
              value: _mostrarAnteriores,
              activeColor: _azul,
              title: Text(
                'Histórico de correções',
                style: _estilo(14, peso: FontWeight.w600),
              ),
              subtitle: Text(
                'Exibir versões anteriores dos registros',
                style: _estilo(12, cor: _secundario),
              ),
              onChanged: (valor) {
                setState(() => _mostrarAnteriores = valor);
              },
            ),
          ),
          if (_mostrarAnteriores) ...[
            const SizedBox(height: 14),
            ..._anteriores.map(_card),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return _EstruturaModal(
      titulo: 'Meus atendimentos',
      subtitulo: 'Histórico dos seus atendimentos',
      icone: Icons.assignment_outlined,
      largura: 700,
      conteudo: _conteudo(),
    );
  }
}

class _DetalhesAtendimento extends StatelessWidget {
  final Map<String, dynamic> registro;

  const _DetalhesAtendimento({required this.registro});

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
            style: _estilo(12, cor: _secundario, peso: FontWeight.w600),
          ),
          const SizedBox(height: 7),
          SelectableText(_valor(valor), style: _estilo(14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _EstruturaModal(
      titulo: 'Detalhes do atendimento',
      subtitulo: _data(registro['data_atendimento']),
      icone: Icons.assignment_outlined,
      largura: 700,

      conteudo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_corrigido(registro))
            _campo(
              'Versão anterior',
              'Este registro foi corrigido posteriormente. Consulte a versão atualizada no histórico.',
            ),
          _campo('Registro', '#${registro['id']}'),
          _campo('Data do atendimento', _data(registro['data_atendimento'])),
          _campo('Tipo de atendimento', _tipos[registro['tipo_atendimento']]),
          _campo('Profissional responsável', registro['enfermeiro_nome']),
          _campo('Unidade de atendimento', registro['upa_nome']),
          if (registro['turma_horario'] != null)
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
            _campo('Registro anterior', '#${registro['registro_anterior_id']}'),
            _campo('Motivo da correção', registro['motivo_correcao']),
          ],
        ],
      ),
    );
  }
}

class _EstruturaModal extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final double largura;
  final Widget conteudo;

  const _EstruturaModal({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.largura,
    required this.conteudo,
  });

  Widget _buildModalHeader(
    BuildContext context, {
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final mobile = size.width < 600;

    return Dialog(
      backgroundColor: const Color(0xFFFFFDF9),
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE6E5DF), width: 1),
      ),
      insetPadding: EdgeInsets.symmetric(
        horizontal: mobile ? 12 : 24,
        vertical: 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: largura,
          maxHeight: size.height * 0.85,
        ),
        child: SizedBox(
          width: largura,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildModalHeader(
                context,
                icon: icone,
                title: titulo,
                subtitle: subtitulo,
                onClose: () => Navigator.of(context, rootNavigator: true).pop(),
              ),
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.all(mobile ? 16 : 22),
                  child: conteudo,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

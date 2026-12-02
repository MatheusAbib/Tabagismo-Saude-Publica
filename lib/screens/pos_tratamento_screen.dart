import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/widgets/header/header_widget.dart';
import 'package:tabagismo_app/widgets/footer_widget.dart';
import 'package:tabagismo_app/widgets/header/modals/meu_acompanhamento_modal.dart';
import 'package:tabagismo_app/widgets/header/modals/sintomas_modal_widget.dart';
import 'package:tabagismo_app/screens/matriculas_screen.dart';

class PosTratamentoScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final Function(String)? onNameUpdated;

  const PosTratamentoScreen({
    super.key,
    required this.userData,
    this.onNameUpdated,
  });

  @override
  State<PosTratamentoScreen> createState() => _PosTratamentoScreenState();
}

class _PosTratamentoScreenState extends State<PosTratamentoScreen> {
  static const _base = Color(0xFFFAF8F3);
  static const _verde = Color(0xFF2F7A63);
  static const _azul = Color(0xFF426E8C);
  static const _terra = Color(0xFF8F4A2C);
  static const _roxo = Color(0xFF65568D);
  static const _texto = Color(0xFF333333);
  static const _secundario = Color(0xFF4E4E4E);

  Map<String, dynamic>? _acompanhamento;
  bool _carregando = true;
  bool _erro = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erro = false;
      _acompanhamento = null;
    });

    try {
      final resposta = await AuthService().verificarMatriculaAtiva();

      if (resposta['hasPostTreatment'] is! bool) {
        throw StateError('Resposta indisponível');
      }

      Map<String, dynamic>? acompanhamento;

      if (resposta['hasPostTreatment'] == true) {
        final lista = resposta['acompanhamentos'];

        if (lista is List) {
          for (final item in lista.whereType<Map>()) {
            if (item['status'] == 'pos_tratamento') {
              acompanhamento = Map<String, dynamic>.from(item);
              break;
            }
          }
        }

        final atual = resposta['acompanhamento'];

        if (acompanhamento == null &&
            atual is Map &&
            atual['status'] == 'pos_tratamento') {
          acompanhamento = Map<String, dynamic>.from(atual);
        }

        if (acompanhamento == null) {
          throw StateError('Acompanhamento indisponível');
        }
      }

      if (!mounted) return;

      setState(() {
        _acompanhamento = acompanhamento;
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

  String _data(dynamic valor) {
    final texto = valor?.toString() ?? '';
    final data = DateTime.tryParse(texto);

    if (data != null) {
      return '${data.day.toString().padLeft(2, '0')}/'
          '${data.month.toString().padLeft(2, '0')}/${data.year}';
    }

    if (RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(texto)) {
      return texto;
    }

    return 'Não informada';
  }

  String _valor(dynamic valor) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? 'Não informado' : texto;
  }

  void _abrirMatriculas() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MyEnrollmentsScreen(
          userData: widget.userData,
          onNameUpdated: widget.onNameUpdated,
        ),
      ),
    );
  }

  Widget _icone(IconData icone, Color cor) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icone, color: cor, size: 23),
    );
  }

  Widget _informacao(IconData icone, String titulo, String valor) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFB8D9CA)),
      ),
      child: Row(
        children: [
          _icone(icone, _verde),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: _estilo(11, cor: _secundario)),
                const SizedBox(height: 5),
                Text(valor, style: _estilo(15, peso: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFD9F0E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB8D9CA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(Icons.medical_services_outlined, _verde),
          const SizedBox(height: 18),
          Text(
            'ACOMPANHAMENTO ASSISTENCIAL',
            style: _estilo(11, cor: _verde, peso: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text('Pós-tratamento', style: _estilo(30, peso: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            'A conclusão dos encontros não encerra seu acompanhamento. '
            'Continue em contato com a equipe de saúde.',
            style: _estilo(13, cor: _secundario),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final largura = constraints.maxWidth < 720
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 3;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: largura,
                    child: _informacao(
                      Icons.verified_outlined,
                      'Situação assistencial',
                      'Em pós-tratamento',
                    ),
                  ),
                  SizedBox(
                    width: largura,
                    child: _informacao(
                      Icons.local_hospital_outlined,
                      'Unidade responsável',
                      _valor(_acompanhamento?['upa_nome']),
                    ),
                  ),
                  SizedBox(
                    width: largura,
                    child: _informacao(
                      Icons.calendar_today_outlined,
                      'Início do pós-tratamento',
                      _data(_acompanhamento?['data_inicio_pos_tratamento']),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _titulo(String categoria, String titulo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          categoria,
          style: _estilo(10, cor: _azul, peso: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(titulo, style: _estilo(25, peso: FontWeight.w600)),
      ],
    );
  }

  Widget _card({
    required IconData icone,
    required String titulo,
    required String descricao,
    required String acao,
    required Color cor,
    required Color fundo,
    required VoidCallback onTap,
  }) {
    return Material(
      color: fundo,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: cor.withValues(alpha: 0.06),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cor.withValues(alpha: 0.20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _icone(icone, cor),
                  const SizedBox(height: 16),
                  Text(titulo, style: _estilo(18, peso: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(descricao, style: _estilo(12, cor: _secundario)),
                ],
              ),
              Column(
                children: [
                  const SizedBox(height: 18),
                  Divider(color: cor.withValues(alpha: 0.18)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          acao,
                          style: _estilo(12, cor: cor, peso: FontWeight.w600),
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, color: cor, size: 18),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modulos() {
    final cards = [
      _card(
        icone: Icons.medical_services_outlined,
        titulo: 'Meus atendimentos',
        descricao: 'Consulte os registros e orientações da equipe de saúde.',
        acao: 'Consultar atendimentos',
        cor: _verde,
        fundo: const Color(0xFFD9F0E6),
        onTap: () => MeuAcompanhamentoModal.show(context),
      ),
      _card(
        icone: Icons.history_rounded,
        titulo: 'Minha trajetória',
        descricao: 'Consulte suas matrículas e o histórico dos encontros.',
        acao: 'Consultar matrículas',
        cor: _azul,
        fundo: const Color(0xFFE1EDF6),
        onTap: _abrirMatriculas,
      ),
      _card(
        icone: Icons.monitor_heart_outlined,
        titulo: 'Meu diário de sintomas',
        descricao:
            'Registre sintomas e acompanhe suas mudanças ao longo do tempo.',
        acao: 'Acessar diário',
        cor: _terra,
        fundo: const Color(0xFFF2E2D7),
        onTap: () => SintomasModalWidget.show(context),
      ),
      _card(
        icone: Icons.flag_outlined,
        titulo: 'Minhas metas',
        descricao: 'Continue acompanhando suas metas e seu progresso pessoal.',
        acao: 'Voltar para minhas metas',
        cor: _roxo,
        fundo: const Color(0xFFE8E5F4),
        onTap: () => Navigator.pop(context, 'metas'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 650) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                cards[i],
              ],
            ],
          );
        }

        if (constraints.maxWidth >= 1100) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
          );
        }

        return Column(
          children: [
            for (var i = 0; i < cards.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[i + 1]),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _orientacao(IconData icone, String titulo, String descricao) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _icone(icone, _verde),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: _estilo(15, peso: FontWeight.w600)),
                const SizedBox(height: 5),
                Text(descricao, style: _estilo(13, cor: _secundario)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prevencao() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E0D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titulo('CUIDADO CONTÍNUO', 'Prevenção de recaídas'),
          const SizedBox(height: 12),
          _orientacao(
            Icons.psychology_outlined,
            'Reconheça seus gatilhos',
            'Identifique situações, ambientes e emoções que aumentam '
                'a vontade de fumar.',
          ),
          const Divider(color: Color(0xFFE4E0D6)),
          _orientacao(
            Icons.directions_walk_outlined,
            'Organize sua rotina',
            'Busque atividades prazerosas e estratégias para lidar '
                'com a vontade de fumar.',
          ),
          const Divider(color: Color(0xFFE4E0D6)),
          _orientacao(
            Icons.support_agent_outlined,
            'Mantenha contato com a equipe',
            'Se voltar a fumar ou sentir dificuldades, procure a unidade '
                'responsável para receber orientação.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context, 'materiais'),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('Explorar materiais de apoio'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _verde,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              side: const BorderSide(color: Color(0xFFB8D9CA)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _apoio() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF3D6782),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.health_and_safety_outlined,
            color: Colors.white,
            size: 30,
          ),
          const SizedBox(height: 16),
          Text(
            'Apoio profissional',
            style: _estilo(23, cor: Colors.white, peso: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Text(
            _valor(_acompanhamento?['upa_nome']),
            style: _estilo(15, cor: Colors.white, peso: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'Procure sua unidade de referência para esclarecer dúvidas, '
            'receber orientações e conversar sobre dificuldades '
            'durante o pós-tratamento.',
            style: _estilo(13, cor: const Color(0xFFD9EAF5)),
          ),
          const SizedBox(height: 18),
          Text(
            'O acompanhamento pela plataforma complementa o cuidado '
            'oferecido pela equipe de saúde.',
            style: _estilo(12, cor: const Color(0xFFD9EAF5)),
          ),
        ],
      ),
    );
  }

  Widget _conteudo() {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.all(70),
        child: Center(child: CircularProgressIndicator(color: _verde)),
      );
    }

    if (_erro || _acompanhamento == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE4E0D6)),
        ),
        child: Column(
          children: [
            _icone(Icons.info_outline, _azul),
            const SizedBox(height: 16),
            Text(
              _erro
                  ? 'Não foi possível consultar seu acompanhamento'
                  : 'Nenhum pós-tratamento ativo',
              textAlign: TextAlign.center,
              style: _estilo(20, peso: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _erro ? _carregar : () => Navigator.pop(context),
              child: Text(_erro ? 'Tentar novamente' : 'Voltar ao início'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _resumo(),
        const SizedBox(height: 32),
        _titulo('MINHA JORNADA', 'Meu acompanhamento'),
        const SizedBox(height: 16),
        _modulos(),
        const SizedBox(height: 32),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_prevencao(), const SizedBox(height: 16), _apoio()],
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: _prevencao()),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: _apoio()),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final mobile = largura < 768;

    return Scaffold(
      backgroundColor: _base,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _PosTratamentoBackground()),
            ),
          ),
          Column(
            children: [
              HeaderWidget(
                title: 'DESFUMO',
                subtitle: 'Apoio ao Tabagismo',
                icon: Icons.smoke_free_outlined,
                userData: widget.userData,
                isHome: true,
                showBackButton: true,
                onBackPressed: () => Navigator.pop(context),
                onNameUpdated: widget.onNameUpdated,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1520),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              mobile ? 16 : 50,
                              mobile ? 24 : 38,
                              mobile ? 16 : 50,
                              48,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _titulo(
                                        'MINHA SAÚDE',
                                        'Meu pós-tratamento',
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Atualizar acompanhamento',
                                      onPressed: _carregando ? null : _carregar,
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        color: _azul,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _conteudo(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const FooterWidget(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PosTratamentoBackground extends CustomPainter {
  const _PosTratamentoBackground();

  void _circulos(Canvas canvas, Offset centro, double raio, Color cor) {
    final preenchimento = Paint()
      ..color = cor.withValues(alpha: 0.035)
      ..style = PaintingStyle.fill;

    final contorno = Paint()
      ..color = cor.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 4; i >= 1; i--) {
      final tamanho = raio * i / 4;

      canvas.drawCircle(centro, tamanho, preenchimento);
      canvas.drawCircle(centro, tamanho, contorno);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mobile = size.width < 768;
    final raio = mobile ? 220.0 : 420.0;

    _circulos(
      canvas,
      Offset(size.width * 0.27, -raio * 0.55),
      raio * 0.85,
      const Color(0xFF426E8C),
    );

    _circulos(
      canvas,
      Offset(size.width + raio * 0.25, size.height * 0.22),
      raio,
      const Color(0xFF426E8C),
    );

    _circulos(
      canvas,
      Offset(-raio * 0.25, size.height * 0.82),
      raio,
      const Color(0xFF5FB89A),
    );
  }

  @override
  bool shouldRepaint(covariant _PosTratamentoBackground oldDelegate) => false;
}

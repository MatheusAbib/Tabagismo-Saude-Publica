import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/api_service.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/screens/sobre_screen.dart';
import 'package:tabagismo_app/widgets/shared/modal_blur.dart';

const _azul = Color(0xFF426E8C);
const _verde = Color(0xFF2F7A63);
const _fundo = Color(0xFFFFFDF9);
const _borda = Color(0xFFE6E5DF);
const _texto = Color(0xFF333333);
const _secundario = Color(0xFF667078);
const _suave = Color(0xFFE1EDF6);
const _erro = Color(0xFFC65D47);

class RecuperarSenhaModal extends StatefulWidget {
  final String emailInicial;

  const RecuperarSenhaModal({super.key, this.emailInicial = ''});

  static Future<void> show(BuildContext context, {String email = ''}) {
    return showBlurDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RecuperarSenhaModal(emailInicial: email),
    );
  }

  @override
  State<RecuperarSenhaModal> createState() => _RecuperarSenhaModalState();
}

class _RecuperarSenhaModalState extends State<RecuperarSenhaModal> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email;
  bool _carregando = false;
  bool _enviado = false;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.emailInicial);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_carregando || !_form.currentState!.validate()) return;

    setState(() {
      _carregando = true;
      _mensagemErro = null;
    });

    try {
      await ApiService().post('/auth/forgot-password', {
        'email': _email.text.trim(),
      });

      if (!mounted) return;

      setState(() => _enviado = true);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _mensagemErro = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _fundo,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _borda),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.of(context).size.height * .85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Cabecalho(
              titulo: 'Recuperar senha',
              subtitulo: 'Segurança da sua conta',
              icone: Icons.lock_reset_outlined,
              fechar: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _enviado
                    ? Column(
                        children: [
                          const _Ilustracao(
                            icone: Icons.mark_email_read_outlined,
                            cor: _verde,
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Confira seu e-mail',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: _texto,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Se o e-mail informado estiver cadastrado, você receberá um link para redefinir sua senha.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _secundario,
                              height: 1.6,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _Aviso(
                            texto:
                                'O link é válido por 30 minutos. Confira também a pasta de spam.',
                          ),
                          const SizedBox(height: 24),
                          _Botao(
                            texto: 'Voltar ao login',
                            icone: Icons.arrow_back_rounded,
                            acao: () => Navigator.of(context).pop(),
                          ),
                        ],
                      )
                    : Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Informe o e-mail cadastrado na sua conta para receber as instruções de recuperação.',
                              style: TextStyle(
                                fontSize: 13,
                                color: _secundario,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 22),
                            TextFormField(
                              controller: _email,
                              enabled: !_carregando,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                labelText: 'E-mail',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: (valor) {
                                if (!RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(valor?.trim() ?? '')) {
                                  return 'Informe um e-mail válido';
                                }
                                return null;
                              },
                              onFieldSubmitted: (_) => _enviar(),
                            ),
                            if (_mensagemErro != null) ...[
                              const SizedBox(height: 14),
                              _Aviso(texto: _mensagemErro!, erro: true),
                            ],
                            const SizedBox(height: 24),
                            _Botao(
                              texto: 'Enviar link de recuperação',
                              icone: Icons.send_outlined,
                              carregando: _carregando,
                              acao: _enviar,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _carregando
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: const Text('Voltar ao login'),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RedefinirSenhaScreen extends StatefulWidget {
  final String token;

  const RedefinirSenhaScreen({super.key, required this.token});

  @override
  State<RedefinirSenhaScreen> createState() => _RedefinirSenhaScreenState();
}

class _RedefinirSenhaScreenState extends State<RedefinirSenhaScreen> {
  final _form = GlobalKey<FormState>();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _validando = true;
  bool _valido = false;
  bool _salvando = false;
  bool _concluido = false;
  bool _ocultarSenha = true;
  bool _ocultarConfirmacao = true;
  String? _mensagemErro;

  @override
  void initState() {
    super.initState();
    _validar();
  }

  @override
  void dispose() {
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _validar() async {
    try {
      final resposta = await ApiService().post('/auth/validate-reset-token', {
        'token': widget.token,
      });

      if (!mounted) return;
      setState(() => _valido = resposta['success'] == true);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _mensagemErro = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _validando = false);
    }
  }

  bool get _tamanho =>
      _senha.text.length >= 6 && utf8.encode(_senha.text).length <= 72;

  bool get _maiuscula => RegExp(r'[A-Z]').hasMatch(_senha.text);

  bool get _minuscula => RegExp(r'[a-z]').hasMatch(_senha.text);

  bool get _numero => RegExp(r'[0-9]').hasMatch(_senha.text);

  bool get _especial => RegExp(r'[^A-Za-z0-9\s]').hasMatch(_senha.text);

  bool get _senhaValida =>
      _tamanho && _maiuscula && _minuscula && _numero && _especial;

  Future<void> _salvar() async {
    if (_salvando ||
        !_senhaValida ||
        _confirmacao.text.isEmpty ||
        _senha.text != _confirmacao.text ||
        !_form.currentState!.validate())
      return;

    setState(() {
      _salvando = true;
      _mensagemErro = null;
    });

    try {
      await ApiService().post('/auth/reset-password', {
        'token': widget.token,
        'senha': _senha.text,
      });

      await AuthService().logout();

      if (!mounted) return;

      _senha.clear();
      _confirmacao.clear();

      setState(() => _concluido = true);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _mensagemErro = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _voltar() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SobreScreen()),
      (_) => false,
    );
  }

  Widget _requisito(String texto, bool atendido) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            atendido ? Icons.check_circle_outline : Icons.circle_outlined,
            color: atendido ? _verde : _secundario,
            size: 16,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 12,
                color: atendido ? _verde : _secundario,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _campoSenha({
    required TextEditingController controller,
    required String rotulo,
    required bool ocultar,
    required VoidCallback alternar,
    required String? Function(String?) validar,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_salvando,
      obscureText: ocultar,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.newPassword],
      onChanged: (_) => setState(() {}),
      validator: validar,
      decoration: InputDecoration(
        labelText: rotulo,
        filled: true,
        fillColor: const Color(0xFFF7F8FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _borda),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _azul),
        ),
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: alternar,
          icon: Icon(
            ocultar ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 19,
          ),
        ),
      ),
    );
  }

  Widget _estado({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String descricao,
  }) {
    return Column(
      children: [
        _Ilustracao(icone: icone, cor: cor),
        const SizedBox(height: 24),
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w600,
            color: _texto,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          descricao,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: _secundario, height: 1.6),
        ),
        const SizedBox(height: 26),
        _Botao(
          texto: 'Voltar ao início',
          icone: Icons.arrow_back_rounded,
          acao: _voltar,
        ),
      ],
    );
  }

  Widget _conteudo() {
    if (_validando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            CircularProgressIndicator(color: _azul),
            SizedBox(height: 20),
            Text('Validando link de recuperação...'),
          ],
        ),
      );
    }

    if (_concluido) {
      return _estado(
        icone: Icons.check_circle_outline,
        cor: _verde,
        titulo: 'Senha redefinida',
        descricao:
            'Sua senha foi alterada com sucesso. Você já pode acessar sua conta utilizando a nova senha.',
      );
    }

    if (!_valido) {
      return _estado(
        icone: Icons.link_off_rounded,
        cor: _erro,
        titulo: 'Link indisponível',
        descricao:
            _mensagemErro ??
            'Este link é inválido ou expirou. Solicite uma nova recuperação de senha.',
      );
    }

    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cadastre uma nova senha para acessar sua conta no Desfumo.',
              style: TextStyle(color: _secundario, fontSize: 13, height: 1.6),
            ),
            const SizedBox(height: 24),
            _campoSenha(
              controller: _senha,
              rotulo: 'Nova senha',
              ocultar: _ocultarSenha,
              alternar: () => setState(() => _ocultarSenha = !_ocultarSenha),
              validar: (_) =>
                  _senhaValida ? null : 'Atenda aos requisitos da senha',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF8F3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borda),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Requisitos da senha',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _texto,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _requisito('Mínimo de 6 caracteres', _tamanho),
                  _requisito('Uma letra maiúscula', _maiuscula),
                  _requisito('Uma letra minúscula', _minuscula),
                  _requisito('Um número', _numero),
                  _requisito('Um caractere especial', _especial),
                  _requisito(
                    'As senhas devem coincidir',
                    _confirmacao.text.isNotEmpty &&
                        _senha.text == _confirmacao.text,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _campoSenha(
              controller: _confirmacao,
              rotulo: 'Confirmar nova senha',
              ocultar: _ocultarConfirmacao,
              alternar: () =>
                  setState(() => _ocultarConfirmacao = !_ocultarConfirmacao),
              validar: (valor) {
                if (valor == null || valor.isEmpty) {
                  return 'Confirme a nova senha';
                }
                if (valor != _senha.text) {
                  return 'As senhas não coincidem';
                }
                return null;
              },
            ),
            if (_mensagemErro != null) ...[
              const SizedBox(height: 16),
              _Aviso(texto: _mensagemErro!, erro: true),
            ],
            const SizedBox(height: 24),
            _Botao(
              texto: 'Redefinir senha',
              icone: Icons.lock_reset_outlined,
              carregando: _salvando,
              acao:
                  _senhaValida &&
                      _confirmacao.text.isNotEmpty &&
                      _senha.text == _confirmacao.text
                  ? _salvar
                  : null,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _salvando ? null : _voltar,
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEFDFC),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tamanho = constraints.maxWidth > 800 ? 1000.0 : 650.0;

                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        top: -tamanho * .45,
                        right: -tamanho * .35,
                        child: SizedBox(
                          width: tamanho,
                          height: tamanho,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (final escala in [1.0, .82, .64, .46, .28])
                                Container(
                                  width: tamanho * escala,
                                  height: tamanho * escala,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _azul.withValues(alpha: .09),
                                      width: 32,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -tamanho * .5,
                        left: -tamanho * .4,
                        child: SizedBox(
                          width: tamanho,
                          height: tamanho,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (final escala in [1.0, .8, .6, .4])
                                Container(
                                  width: tamanho * escala,
                                  height: tamanho * escala,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _verde.withValues(alpha: .08),
                                      width: 30,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final mobile = constraints.maxWidth < 600;
                final espacamento = mobile ? 16.0 : 32.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(espacamento),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight > espacamento * 2
                          ? constraints.maxHeight - espacamento * 2
                          : 0,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: mobile ? 48 : 64,
                                  height: mobile ? 48 : 64,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _azul,
                                    borderRadius: BorderRadius.circular(
                                      mobile ? 13 : 17,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.smoke_free,
                                    color: Colors.white,
                                    size: mobile ? 28 : 36,
                                  ),
                                ),
                                SizedBox(width: mobile ? 12 : 16),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'DESFUMO',
                                      style: TextStyle(
                                        fontFamily: 'BebasNeue',
                                        fontSize: mobile ? 31 : 42,
                                        fontWeight: FontWeight.w400,
                                        letterSpacing: 0.7,
                                        color: _texto,
                                        height: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Apoio ao Tabagismo',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: _secundario,
                                        fontSize: mobile ? 11 : 14,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: mobile ? 24 : 32),
                            Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _borda),
                              ),
                              child: Column(
                                children: [
                                  const _Cabecalho(
                                    titulo: 'Redefinir senha',
                                    subtitulo: 'Segurança da sua conta',
                                    icone: Icons.lock_reset_outlined,
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(mobile ? 20 : 28),
                                    child: _conteudo(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 15,
                                  color: _secundario,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'Segurança e privacidade',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _secundario,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Cabecalho extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final VoidCallback? fechar;

  const _Cabecalho({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    this.fechar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _borda)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _suave,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: _azul, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: _texto,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: const TextStyle(fontSize: 12, color: _secundario),
                ),
              ],
            ),
          ),
          if (fechar != null)
            InkWell(
              onTap: fechar,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  border: Border.all(color: _borda),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 19,
                  color: _secundario,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Ilustracao extends StatelessWidget {
  final IconData icone;
  final Color cor;

  const _Ilustracao({required this.icone, required this.cor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final tamanho in [112.0, 84.0])
            Container(
              width: tamanho,
              height: tamanho,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cor.withValues(alpha: .08),
              ),
            ),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
            child: Icon(icone, color: Colors.white, size: 27),
          ),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  final String texto;
  final bool erro;

  const _Aviso({required this.texto, this.erro = false});

  @override
  Widget build(BuildContext context) {
    final cor = erro ? _erro : _azul;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            erro ? Icons.error_outline : Icons.info_outline,
            color: cor,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: cor, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Botao extends StatelessWidget {
  final String texto;
  final IconData icone;
  final VoidCallback? acao;
  final bool carregando;

  const _Botao({
    required this.texto,
    required this.icone,
    required this.acao,
    this.carregando = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: ElevatedButton(
        onPressed: carregando ? null : acao,
        style: ElevatedButton.styleFrom(
          backgroundColor: _verde,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: carregando
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icone, size: 19),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      texto,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
}

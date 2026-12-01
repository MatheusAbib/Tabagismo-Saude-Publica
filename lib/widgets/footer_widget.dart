import 'package:flutter/material.dart';

class FooterWidget extends StatelessWidget {
  const FooterWidget({super.key});

  static const Color _background = Color(0xFFFFFDF9);
  static const Color _foreground = Color(0xFF333333);
  static const Color _body = Color(0xFF4E4E4E);
  static const Color _secondary = Color(0xFF667078);
  static const Color _primary = Color(0xFF426E8C);
  static const Color _softBlue = Color(0xFFE1EDF6);
  static const Color _border = Color(0xFFE4E0D6);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 768;
    final horizontalPadding = isMobile ? 20.0 : (width < 1200 ? 24.0 : 50.0);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        isMobile ? 32 : 40,
        horizontalPadding,
        isMobile ? 20 : 22,
      ),
      decoration: const BoxDecoration(
        color: _background,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile)
            Column(
              children: [
                _buildBrand(true),
                const SizedBox(height: 26),
                _buildContact(true),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: _buildBrand(false)),
                const SizedBox(width: 40),
                _buildContact(false),
              ],
            ),
          SizedBox(height: isMobile ? 28 : 32),
          const Divider(color: _border, thickness: 1, height: 1),
          const SizedBox(height: 18),
          _buildBottomBar(isMobile),
        ],
      ),
    );
  }

  Widget _buildBrand(bool isMobile) {
    return Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isMobile ? 37 : 42,
              height: isMobile ? 37 : 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _primary,
                borderRadius: BorderRadius.circular(isMobile ? 10 : 11),
              ),
              child: Icon(
                Icons.smoke_free_outlined,
                color: Colors.white,
                size: isMobile ? 22 : 25,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DESFUMO',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: isMobile ? 25 : 29,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.7,
                    color: _foreground,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Apoio ao Tabagismo',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 10,
                    fontFamily: 'Inter',
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 17),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Text(
            'Orientação, tratamento e acompanhamento para pessoas que desejam parar de fumar.',
            textAlign: isMobile ? TextAlign.center : TextAlign.start,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1.7,
              color: _body,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContact(bool isMobile) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        const Text(
          'Informações em saúde',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            color: _secondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _softBlue,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCADDEB)),
              ),
              child: const Icon(
                Icons.phone_outlined,
                color: _primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Disque Saúde',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _foreground,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  '136',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: _primary,
                    height: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomBar(bool isMobile) {
    final year = DateTime.now().year;

    final copyright = Text(
      '© $year Desfumo. Todos os direitos reservados.',
      textAlign: isMobile ? TextAlign.center : TextAlign.start,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 10,
        color: _secondary,
        height: 1.5,
      ),
    );

    const institutional = Text(
      'Programa de Apoio ao Tabagismo',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 10,
        color: _secondary,
        height: 1.5,
      ),
    );

    if (isMobile) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [copyright, const SizedBox(height: 6), institutional],
      );
    }

    return Row(
      children: [
        Expanded(child: copyright),
        const SizedBox(width: 20),
        institutional,
      ],
    );
  }
}

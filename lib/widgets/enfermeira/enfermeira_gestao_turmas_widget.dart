import 'package:flutter/material.dart';
import 'package:tabagismo_app/widgets/enfermeira/enfermeira_turmas_widget.dart';

class GestaoTurmasWidget extends StatefulWidget {
  final int upaId;
  final int versao;
  const GestaoTurmasWidget({super.key, required this.upaId, this.versao = 0});
  @override
  State<GestaoTurmasWidget> createState() => _GestaoTurmasWidgetState();
}

class _GestaoTurmasWidgetState extends State<GestaoTurmasWidget>
    with AutomaticKeepAliveClientMixin<GestaoTurmasWidget> {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListaPresencaWidget(upaId: widget.upaId, versao: widget.versao);
  }
}

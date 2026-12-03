import 'package:tabagismo_app/services/api_service.dart';

class ProntuarioService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> listar(int usuarioId) async {
    return await _api.get('/enfermeira/prontuario/$usuarioId');
  }

  Future<Map<String, dynamic>> detalhar(int registroId) async {
    return await _api.get('/enfermeira/prontuario/registro/$registroId');
  }

  Future<Map<String, dynamic>> criar({
    required int usuarioId,
    required String dataAtendimento,
    required String tipoAtendimento,
    required String situacaoTabagismo,
    required String observacoes,
    int? matriculaId,
    int? acompanhamentoId,
    int? agendamentoId,
    int? cronogramaId,
    int? cigarrosPorDia,
    String? sintomas,
    String? orientacoes,
    String? encaminhamentos,
  }) async {
    return await _api.post('/enfermeira/prontuario', {
      'usuarioId': usuarioId,
      'dataAtendimento': dataAtendimento,
      'tipoAtendimento': tipoAtendimento,
      'situacaoTabagismo': situacaoTabagismo,
      'observacoes': observacoes.trim(),
      'matriculaId': matriculaId,
      'acompanhamentoId': acompanhamentoId,
      'agendamentoId': agendamentoId,
      'cronogramaId': cronogramaId,
      'cigarrosPorDia': cigarrosPorDia,
      'sintomas': sintomas?.trim(),
      'orientacoes': orientacoes?.trim(),
      'encaminhamentos': encaminhamentos?.trim(),
    });
  }

  Future<Map<String, dynamic>> corrigir({
    required int registroId,
    required String situacaoTabagismo,
    required String observacoes,
    required String motivoCorrecao,
    int? cigarrosPorDia,
    String? sintomas,
    String? orientacoes,
    String? encaminhamentos,
  }) async {
    return await _api.post('/enfermeira/prontuario/$registroId/correcao', {
      'situacaoTabagismo': situacaoTabagismo,
      'observacoes': observacoes.trim(),
      'motivoCorrecao': motivoCorrecao.trim(),
      'cigarrosPorDia': cigarrosPorDia,
      'sintomas': sintomas?.trim(),
      'orientacoes': orientacoes?.trim(),
      'encaminhamentos': encaminhamentos?.trim(),
    });
  }

  Future<Map<String, dynamic>> listarMeuProntuario() async {
    return await _api.get('/user/prontuario');
  }
}

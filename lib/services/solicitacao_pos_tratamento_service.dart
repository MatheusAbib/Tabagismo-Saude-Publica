import 'package:tabagismo_app/services/api_service.dart';

class SolicitacaoPosTratamentoService {
  final ApiService _api = ApiService();

  static const _base = '/agendamentos-pos-tratamento';

  Future<Map<String, dynamic>> listarPaciente(int id) {
    return _api.get('$_base/paciente/$id/solicitacoes');
  }

  Future<Map<String, dynamic>> listarEnfermeira() {
    return _api.get('$_base/enfermeira/solicitacoes');
  }

  Future<Map<String, dynamic>> criar(int id, Map<String, dynamic> dados) {
    return _api.post('$_base/paciente/$id/solicitacoes', dados);
  }

  Future<Map<String, dynamic>> cancelar(int id) {
    return _api.post('$_base/paciente/solicitacoes/$id/cancelar', {});
  }

  Future<Map<String, dynamic>> resolver(int id, Map<String, dynamic> dados) {
    return _api.post('$_base/enfermeira/solicitacoes/$id/resolver', dados);
  }

  Future<Map<String, dynamic>> cancelarAtendimento(
    int id,
    String motivo,
    Map<String, dynamic>? solicitacao,
  ) {
    return _api.post('$_base/paciente/$id/cancelar', {
      'motivo': motivo,
      if (solicitacao != null) 'solicitacao': solicitacao,
    });
  }
}

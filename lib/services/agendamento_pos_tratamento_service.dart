import 'package:tabagismo_app/services/api_service.dart';

class AgendamentoPosTratamentoService {
  final ApiService _api = ApiService();

  static const _base = '/agendamentos-pos-tratamento';

  Future<Map<String, dynamic>> listarEnfermeira(int acompanhamentoId) {
    return _api.get(
      '$_base/enfermeira/acompanhamentos/$acompanhamentoId/agendamentos',
    );
  }

  Future<Map<String, dynamic>> listarPaciente(int acompanhamentoId) {
    return _api.get('$_base/paciente/$acompanhamentoId');
  }

  Future<Map<String, dynamic>> criar({
    required int acompanhamentoId,
    required String data,
    required String horario,
    String? observacoes,
  }) {
    return _api.post(
      '$_base/enfermeira/acompanhamentos/$acompanhamentoId/agendamentos',
      {
        'data_agendamento': data,
        'horario': horario,
        'observacoes': observacoes?.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> reagendar({
    required int id,
    required String data,
    required String horario,
    String? observacoes,
  }) {
    return _api.post('$_base/enfermeira/agendamentos/$id/reagendar', {
      'data_agendamento': data,
      'horario': horario,
      'observacoes': observacoes?.trim(),
    });
  }

  Future<Map<String, dynamic>> cancelarEnfermeira(int id, String motivo) {
    return _api.post('$_base/enfermeira/agendamentos/$id/cancelar', {
      'motivo': motivo.trim(),
    });
  }

  Future<Map<String, dynamic>> cancelarPaciente(int id, String motivo) {
    return _api.post('$_base/paciente/$id/cancelar', {'motivo': motivo.trim()});
  }

  Future<Map<String, dynamic>> registrarFalta(int id) {
    return _api.post(
      '$_base/enfermeira/agendamentos/$id/falta',
      <String, dynamic>{},
    );
  }
}

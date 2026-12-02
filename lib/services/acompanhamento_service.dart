import 'package:tabagismo_app/services/api_service.dart';

class AcompanhamentoService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> listar({
    int page = 1,
    int limit = 10,
    String search = '',
    String status = '',
  }) {
    return _api.get(
      '/enfermeira/acompanhamentos',
      queryParams: {
        'page': page.toString(),
        'limit': limit.toString(),
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (status.isNotEmpty) 'status': status,
      },
    );
  }

  Future<Map<String, dynamic>> contadores() {
    return _api.get('/enfermeira/acompanhamentos/contadores');
  }

  Future<Map<String, dynamic>> consultarFicha(int usuarioId) {
    return _api.get('/enfermeira/usuarios/$usuarioId');
  }

  Future<Map<String, dynamic>> encerrar({
    required int acompanhamentoId,
    required String status,
    required String motivo,
  }) {
    if (acompanhamentoId <= 0) {
      throw ArgumentError('Acompanhamento inválido.');
    }

    if (!['encerrado', 'interrompido'].contains(status)) {
      throw ArgumentError('Situação inválida.');
    }

    final justificativa = motivo.trim();

    if (justificativa.isEmpty || justificativa.length > 2000) {
      throw ArgumentError('Informe uma justificativa válida.');
    }

    return _api.post('/enfermeira/acompanhamentos/$acompanhamentoId/encerrar', {
      'status': status,
      'motivo': justificativa,
    });
  }
}

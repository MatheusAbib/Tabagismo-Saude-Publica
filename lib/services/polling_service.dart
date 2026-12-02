import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:tabagismo_app/services/auth_service.dart';
import 'package:tabagismo_app/services/notification_service.dart';

class PollingService extends ChangeNotifier {
  Timer? _timer;
  bool _isRunning = false;
  bool _consultando = false;
  int _sessao = 0;
  int _notificacoesNaoLidas = 0;
  bool _temMatriculaAtiva = false;
  bool _temAcompanhamentoAtivo = false;
  bool _temPosTratamento = false;
  bool _podeMatricular = false;
  Map<String, dynamic>? _ultimaMatricula;
  Map<String, dynamic>? _acompanhamento;
  String _assinaturaAssistencial = '';
  String _assinaturaNotificacoes = '';
  int _versao = 0;

  final AuthService _authService = AuthService();

  bool get isRunning => _isRunning;
  int get notificacoesNaoLidas => _notificacoesNaoLidas;
  bool get temMatriculaAtiva => _temMatriculaAtiva;
  bool get temAcompanhamentoAtivo => _temAcompanhamentoAtivo;
  bool get temPosTratamento => _temPosTratamento;
  bool get podeMatricular => _podeMatricular;
  Map<String, dynamic>? get ultimaMatricula => _ultimaMatricula;
  Map<String, dynamic>? get acompanhamento => _acompanhamento;
  int get versao => _versao;

  void startPolling() {
    if (_isRunning) return;

    _isRunning = true;
    _sessao++;

    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());

    _poll();
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _consultando = false;
    _sessao++;
    _notificacoesNaoLidas = 0;
    _temMatriculaAtiva = false;
    _temAcompanhamentoAtivo = false;
    _temPosTratamento = false;
    _podeMatricular = false;
    _ultimaMatricula = null;
    _acompanhamento = null;
    _assinaturaAssistencial = '';
    _assinaturaNotificacoes = '';
  }

  Future<void> _poll() async {
    if (!_isRunning || _consultando) return;

    final sessao = _sessao;
    _consultando = true;

    bool sessaoValida() => _isRunning && sessao == _sessao;

    try {
      final isLoggedIn = await _authService.isPacienteLogado();

      if (!isLoggedIn || !sessaoValida()) return;

      bool mudou = false;

      try {
        final response = await NotificationService.getNotificacoes();

        if (!sessaoValida()) return;

        if (response['notificacoes'] is List) {
          final quantidade = int.tryParse('${response['naoLidas']}') ?? 0;

          final assinatura = jsonEncode(response['notificacoes']);

          if (quantidade != _notificacoesNaoLidas ||
              assinatura != _assinaturaNotificacoes) {
            mudou = true;
          }

          _notificacoesNaoLidas = quantidade;
          _assinaturaNotificacoes = assinatura;
        }
      } catch (_) {}

      try {
        if (!await _authService.isPacienteLogado() || !sessaoValida()) {
          return;
        }

        final response = await _authService.verificarMatriculaAtiva();

        if (!sessaoValida()) return;

        if (response['canEnroll'] is bool) {
          final assinatura = jsonEncode({
            'hasActiveEnrollment': response['hasActiveEnrollment'],
            'hasActiveFollowUp': response['hasActiveFollowUp'],
            'hasPostTreatment': response['hasPostTreatment'],
            'canEnroll': response['canEnroll'],
            'enrollment': response['enrollment'],
            'acompanhamento': response['acompanhamento'],
            'acompanhamentos': response['acompanhamentos'],
          });

          if (assinatura != _assinaturaAssistencial) {
            mudou = true;
          }

          _assinaturaAssistencial = assinatura;
          _temMatriculaAtiva = response['hasActiveEnrollment'] == true;
          _temAcompanhamentoAtivo = response['hasActiveFollowUp'] == true;
          _temPosTratamento = response['hasPostTreatment'] == true;
          _podeMatricular = response['canEnroll'] == true;

          final matricula = response['enrollment'];
          final acompanhamento = response['acompanhamento'];

          _ultimaMatricula = matricula is Map
              ? Map<String, dynamic>.from(matricula)
              : null;

          _acompanhamento = acompanhamento is Map
              ? Map<String, dynamic>.from(acompanhamento)
              : null;
        }
      } catch (_) {}

      if (mudou && sessaoValida()) {
        _versao++;
        notifyListeners();
      }
    } catch (_) {
    } finally {
      if (sessao == _sessao) {
        _consultando = false;
      }
    }
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}

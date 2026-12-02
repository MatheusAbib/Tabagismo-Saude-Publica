import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:tabagismo_app/utils/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _token;
  Timer? _expirationTimer;
  bool _expiring = false;
  Future<void> Function()? onSessionExpired;

  static DateTime? expirationOf(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );

      final exp = payload['exp'];
      if (exp is! num) return null;

      return DateTime.fromMillisecondsSinceEpoch(
        (exp * 1000).toInt(),
        isUtc: true,
      );
    } catch (_) {
      return null;
    }
  }

  static bool isTokenValid(String? token) {
    if (token == null || token.isEmpty) return false;
    final expiration = expirationOf(token);
    return expiration != null && expiration.isAfter(DateTime.now().toUtc());
  }

  void setToken(String? token) {
    _expirationTimer?.cancel();
    _expirationTimer = null;
    _token = token;

    if (token == null || token.isEmpty) return;

    final expiration = expirationOf(token);

    if (expiration == null || !isTokenValid(token)) {
      unawaited(expireSession(token));
      return;
    }

    _expirationTimer = Timer(
      expiration.difference(DateTime.now().toUtc()),
      () => unawaited(expireSession(token)),
    );
  }

  Future<void> checkSession() async {
    if (_expiring) return;

    final prefs = await SharedPreferences.getInstance();
    final token = _token ?? prefs.getString('token');

    if (token == null) return;

    if (!isTokenValid(token)) {
      await expireSession(token);
    } else if (_token == null) {
      setToken(token);
    }
  }

  Future<void> expireSession(String token) async {
    if (_expiring) return;
    if (_token != null && _token != token) return;

    _expiring = true;
    _expirationTimer?.cancel();
    _expirationTimer = null;
    _token = null;

    try {
      final prefs = await SharedPreferences.getInstance();

      if (prefs.getString('token') != token) return;

      for (final key in [
        'token',
        'user_data',
        'user_nome',
        'user_email',
        'user_id',
        'is_admin',
        'tipo_usuario',
        'upa_id',
      ]) {
        await prefs.remove(key);
      }

      await onSessionExpired?.call();
    } finally {
      _expiring = false;
    }
  }

  String? get token => _token;

  Future<String?> _getTokenFromStorage() async {
    if (_expiring) return null;

    final prefs = await SharedPreferences.getInstance();
    final token = _token ?? prefs.getString('token');

    if (token == null) return null;

    if (!isTokenValid(token)) {
      await expireSession(token);
      throw Exception('Sessão expirada');
    }

    if (_token == null) setToken(token);

    return token;
  }

  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final token = await _getTokenFromStorage();
    final url = Uri.parse('${Constants.baseUrl}$endpoint');
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final response = await http.post(
      url,
      headers: headers,
      body: json.encode(data),
    );

    return _handleResponse(response, endpoint, token);
  }

  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParams,
  }) async {
    final token = await _getTokenFromStorage();
    Uri url = Uri.parse('${Constants.baseUrl}$endpoint');
    if (queryParams != null) {
      url = url.replace(queryParameters: queryParams);
    }

    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final response = await http.get(url, headers: headers);
    return _handleResponse(response, endpoint, token);
  }

  Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final token = await _getTokenFromStorage();
    final url = Uri.parse('${Constants.baseUrl}$endpoint');
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final response = await http.put(
      url,
      headers: headers,
      body: json.encode(data),
    );

    return _handleResponse(response, endpoint, token);
  }

  Future<Map<String, dynamic>> delete(String endpoint) async {
    final token = await _getTokenFromStorage();
    final url = Uri.parse('${Constants.baseUrl}$endpoint');
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final response = await http.delete(url, headers: headers);

    return _handleResponse(response, endpoint, token);
  }

  Future<Map<String, dynamic>> _handleResponse(
    http.Response response,
    String endpoint,
    String? requestToken,
  ) async {
    if (requestToken != null &&
        response.statusCode == 401 &&
        !endpoint.startsWith('/auth/')) {
      await expireSession(requestToken);
      throw Exception('Sessão expirada');
    }

    if (requestToken != null && (_expiring || _token != requestToken)) {
      throw Exception('Sessão encerrada');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      String mensagem = 'Erro na requisição: ${response.statusCode}';
      try {
        final body = json.decode(response.body);
        if (body['error'] != null) {
          mensagem = body['error'];
        } else if (body['message'] != null) {
          mensagem = body['message'];
        }
      } catch (_) {}
      throw Exception(mensagem);
    }
  }
}

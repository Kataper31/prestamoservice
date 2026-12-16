import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'secure_storage_service.dart';

class AuthService extends ChangeNotifier {
  final SecureStorageService storageService;

  String? _token;

  AuthService({required this.storageService});

  String? get token => _token;
  bool get isAuthenticated => _token != null;

  DateTime? get expirationDate {
    if (_token == null) return null;

    try {
      final parts = _token!.split('.');
      if (parts.length != 3) return null;

      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;

      final exp = payload['exp'];
      if (exp is! int) return null;

      return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    } catch (_) {
      return null;
    }
  }

  Future<void> restoreSession() async {
    final savedToken = await storageService.readToken();

    if (savedToken == null) {
      _token = null;
      return;
    }

    _token = savedToken;
    final expiration = expirationDate;

    if (expiration == null || expiration.isBefore(DateTime.now())) {
      await logout();
      return;
    }

    notifyListeners();
  }

  Future<void> register({
    required String nombre,
    required String email,
    required String password,
  }) async {
    await _authenticate(
      path: '/auth/register',
      data: {
        'nombre': nombre.trim(),
        'conforme': true,
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<void> recuperar(String email, String codigo, String password) async {
    final r = await http
        .post(Uri.parse('${ApiConfig.baseUrl}/auth/recuperar'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(
                {'email': email, 'codigo': codigo, 'password': password}))
        .timeout(const Duration(seconds: 30));
    if (r.statusCode != 200)
      throw Exception(
          'Revisa el correo, el código y la nueva contraseña de al menos 8 caracteres.');
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _authenticate(
      path: '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
      },
    );
  }

  Future<void> _authenticate({
    required String path,
    required Map<String, dynamic> data,
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 45));

    final body = _decodeBody(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_messageFrom(body, response.statusCode));
    }

    if (body is! Map || body['token'] is! String) {
      throw Exception('La API no devolvió un token válido.');
    }

    _token = body['token'] as String;
    await storageService.saveToken(_token!);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    await storageService.deleteToken();
    notifyListeners();
  }

  dynamic _decodeBody(http.Response response) {
    if (response.body.isEmpty) return null;

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  String _messageFrom(dynamic body, int statusCode) {
    if (body is Map && body['message'] != null) {
      return body['message'].toString();
    }
    return 'Error HTTP $statusCode';
  }
}

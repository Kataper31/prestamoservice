import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';
import '../models/prestamo.dart';

class PrestamoService {
  final AuthService auth;
  PrestamoService(this.auth);
  Future<dynamic> ejecutar(String ruta,
      {String metodo = 'GET', Datos? datos}) async {
    final req = http.Request(metodo, Uri.parse('${ApiConfig.baseUrl}/$ruta'));
    req.headers.addAll({
      'Authorization': 'Bearer ${auth.token}',
      'Content-Type': 'application/json; charset=utf-8'
    });
    if (datos != null) req.body = jsonEncode(datos);
    final res = await req
        .send()
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 40));
    if (res.statusCode == 401) {
      await auth.logout();
      throw Exception('Sesión vencida');
    }
    final body =
        res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 400)
      throw Exception(body?['message'] ?? 'Error ${res.statusCode}');
    return body;
  }

  Future<List<Datos>> clientes() async =>
      (await ejecutar('clientes') as List).cast<Datos>();
  Future<List<Prestamo>> prestamos() async =>
      (await ejecutar('prestamos') as List).map((e) => Prestamo(e)).toList();
}

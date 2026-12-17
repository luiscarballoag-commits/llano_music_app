import 'dart:convert';

import 'package:http/http.dart' as http;

class VerificarVersionService {
  VerificarVersionService._();

  static final VerificarVersionService instance =
      VerificarVersionService._();

  static const String _url =
      'https://fhpvfvbwxjclwhysbqab.supabase.co/rest/v1/configuracion_version_app?select=minimum_build,latest_version,download_url,message&id=eq.1';

  static const String _anonKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  Future<Map<String, dynamic>?> consultarVersion() async {
    try {
      final respuesta = await http.get(
        Uri.parse(_url),
        headers: {
          'apikey': _anonKey,
          'Authorization': 'Bearer $_anonKey',
        },
      ).timeout(const Duration(seconds: 10));

      if (respuesta.statusCode != 200) {
        return null;
      }

      final dynamic resultado = jsonDecode(respuesta.body);

      if (resultado is List && resultado.isNotEmpty) {
        final fila = resultado.first;
        if (fila is Map<String, dynamic>) {
          return fila;
        }
      }

      return null;
    } catch (_) {
      return null;
    }
  }
}

import 'dart:convert';

import 'package:http/http.dart' as http;

class PublicidadRemotaService {
  PublicidadRemotaService._();

  static final PublicidadRemotaService instance = PublicidadRemotaService._();

  static const String publicidadUrl =
      'https://raw.githubusercontent.com/luiscarballoag-commits/llano_music_catalogo/master/publicidad.json';

  Future<List<Map<String, dynamic>>> cargarPublicidades() async {
    try {
      final respuesta = await http
          .get(Uri.parse(publicidadUrl))
          .timeout(const Duration(seconds: 15));

      if (respuesta.statusCode != 200) {
        throw Exception(
          'No se pudo descargar la publicidad. '
          'Código: ${respuesta.statusCode}',
        );
      }

      final dynamic datos = jsonDecode(respuesta.body);

      if (datos is! Map<String, dynamic>) {
        throw Exception('El catálogo publicitario no tiene un formato válido.');
      }

      final dynamic publicidades = datos['publicidades'];

      if (publicidades is! List) {
        throw Exception('No se encontró una lista válida de publicidades.');
      }

      final resultado = <Map<String, dynamic>>[];

      for (final elemento in publicidades) {
        if (elemento is! Map) continue;

        final anuncio = Map<String, dynamic>.from(elemento);

        final activo = anuncio['activo'] == true;
        final mensaje = anuncio['mensaje']?.toString().trim() ?? '';

        if (!activo || mensaje.isEmpty) continue;

        final duracion = (anuncio['duracion'] as num?)?.toInt() ?? 15;
        anuncio['duracion'] = duracion < 5 ? 5 : duracion;

        anuncio['orden'] = (anuncio['orden'] as num?)?.toInt() ?? 0;

        resultado.add(anuncio);
      }

      resultado.sort(
        (a, b) => (a['orden'] as int).compareTo(b['orden'] as int),
      );

      return resultado;
    } catch (e) {
      throw Exception('Error cargando publicidad remota: $e');
    }
  }
}

import '../cancion.dart';
import '../data/all_songs.dart';
import '../services/catalogo_remoto_service.dart';
import '../services/novedades_service.dart';

class CatalogoMusicRepository {
  CatalogoMusicRepository._();

  static final CatalogoMusicRepository instance = CatalogoMusicRepository._();

  final List<Cancion> _cancionesLocales = List<Cancion>.from(allSongs);
  final List<Cancion> _cancionesRemotas = [];

  bool _premiumActivo = false;

  List<Cancion> get canciones => List.unmodifiable([
    ..._cancionesLocales,
    if (_premiumActivo) ..._cancionesRemotas,
  ]);

  List<Cancion> get cancionesPremium =>
      _premiumActivo ? List.unmodifiable(_cancionesRemotas) : const [];

  void establecerPremiumActivo(bool activo) {
    _premiumActivo = activo;
  }

  Future<void> cargarCatalogoRemoto() async {
    if (!_premiumActivo) return;

    try {
      final remotas = await CatalogoRemotoService.instance.cargarCatalogo();

      if (!_premiumActivo) return;

      final albumesPorId = <String, Map<String, dynamic>>{};

      for (final item in remotas) {
        if (item['tipo'] != 'album') continue;

        final albumId = item['albumId']?.toString().trim() ?? '';

        if (albumId.isNotEmpty) {
          albumesPorId[albumId] = item;
        }
      }

      for (final item in remotas) {
        if (!_premiumActivo) return;

        final titulo = item['titulo']?.toString().trim() ?? '';
        final artista = item['artista']?.toString().trim() ?? '';
        final audio = item['audio']?.toString().trim() ?? '';

        if (titulo.isEmpty || artista.isEmpty || audio.isEmpty) {
          continue;
        }

        final albumIdOriginal = item['albumId']?.toString().trim() ?? '';

        final albumValido =
            albumIdOriginal.isNotEmpty &&
            albumesPorId.containsKey(albumIdOriginal);

        final datosAlbum = albumValido ? albumesPorId[albumIdOriginal]! : null;

        final tipo = albumValido ? 'album' : 'sencillo';

        final album = datosAlbum?['album']?.toString();
        final albumId = albumValido ? albumIdOriginal : null;

        final imagenAlbum = datosAlbum?['imagen']?.toString().trim() ?? '';

        final imagen = imagenAlbum.isNotEmpty
            ? imagenAlbum
            : _obtenerImagen(item, artista);

        final existenteLocal = _buscarIndice(
          _cancionesLocales,
          artista,
          titulo,
        );

        final existenteRemoto = _buscarIndice(
          _cancionesRemotas,
          artista,
          titulo,
        );

        if (existenteLocal >= 0) {
          if (albumValido) {
            final existente = _cancionesLocales[existenteLocal];

            _cancionesLocales[existenteLocal] = _crearCancion(
              artista: existente.artista,
              titulo: existente.titulo,
              audio: existente.audio,
              imagen: imagen,
              tipo: tipo,
              album: album,
              albumId: albumId,
              datosAlbum: datosAlbum,
              item: item,
            );
          }

          continue;
        }

        if (existenteRemoto >= 0) {
          if (albumValido) {
            final existente = _cancionesRemotas[existenteRemoto];

            _cancionesRemotas[existenteRemoto] = _crearCancion(
              artista: existente.artista,
              titulo: existente.titulo,
              audio: existente.audio,
              imagen: imagen,
              tipo: tipo,
              album: album,
              albumId: albumId,
              datosAlbum: datosAlbum,
              item: item,
            );
          }

          continue;
        }

        _cancionesRemotas.add(
          _crearCancion(
            artista: artista,
            titulo: titulo,
            audio: audio,
            imagen: imagen,
            tipo: tipo,
            album: album,
            albumId: albumId,
            datosAlbum: datosAlbum,
            item: item,
          ),
        );

        final id = item['id']?.toString().trim() ?? '';

        if (id.isNotEmpty) {
          await NovedadesService.instance.agregar(
            id: id,
            tipo: tipo,
            titulo: titulo,
            artista: artista,
            album: album,
          );
        }
      }
    } catch (_) {
      // Si falla Internet, se conserva el catálogo disponible.
    }
  }

  int _buscarIndice(List<Cancion> canciones, String artista, String titulo) {
    return canciones.indexWhere(
      (cancion) =>
          cancion.artista.trim().toLowerCase() ==
              artista.trim().toLowerCase() &&
          cancion.titulo.trim().toLowerCase() == titulo.trim().toLowerCase(),
    );
  }

  Cancion _crearCancion({
    required String artista,
    required String titulo,
    required String audio,
    required String imagen,
    required String tipo,
    required String? album,
    required String? albumId,
    required Map<String, dynamic>? datosAlbum,
    required Map<String, dynamic> item,
  }) {
    return Cancion(
      artista: artista,
      titulo: titulo,
      imagen: imagen,
      audio: audio,
      tipo: tipo,
      album: album,
      albumId: albumId,
      descripcionAlbum: datosAlbum?['descripcionAlbum']?.toString(),
      genero: datosAlbum?['genero']?.toString() ?? item['genero']?.toString(),
      anio: _convertirEntero(datosAlbum?['anio'] ?? item['anio']),
      duracion: item['duracion']?.toString(),
      numero: _convertirEntero(item['numero']),
    );
  }

  int? _convertirEntero(dynamic valor) {
    if (valor == null) return null;
    if (valor is int) return valor;
    return int.tryParse(valor.toString());
  }

  String _obtenerImagen(Map<String, dynamic> item, String artista) {
    final imagenRemota = item['imagen']?.toString().trim();

    if (imagenRemota != null && imagenRemota.isNotEmpty) {
      return imagenRemota;
    }

    return _buscarImagenArtista(artista);
  }

  String _buscarImagenArtista(String artista) {
    for (final cancion in allSongs) {
      if (cancion.artista.toLowerCase() == artista.toLowerCase()) {
        return cancion.imagen;
      }
    }

    return 'assets/images/logo/logo_llano_music.png';
  }
}

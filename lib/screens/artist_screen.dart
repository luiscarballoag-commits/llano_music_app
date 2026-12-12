import 'package:flutter/material.dart';

import '../cancion.dart';
import '../models/artist.dart';
import '../player_page.dart';
import '../services/audio_player_service.dart';
import '../services/analytics_service.dart';
import '../repositories/catalogo_music_repository.dart';
import '../widgets/agregar_a_playlist_dialog.dart';

class ArtistScreen extends StatefulWidget {
  final Artist artist;

  const ArtistScreen({super.key, required this.artist});

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.logArtistView(artist: widget.artist.nombre);
  }

  Future<void> _reproducirCancion(
    BuildContext context,
    List<Cancion> canciones,
    int indice,
  ) async {
    final cancion = canciones[indice];

    AudioPlayerService.instance.cargarCola(canciones, indice);

    await AudioPlayerService.instance.play(
      audio: cancion.audio,
      tituloCancion: cancion.titulo,
      artistaCancion: cancion.artista,
      imagenCancion: cancion.imagen,
    );

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PlayerPage()),
    );
  }

  Widget _imagenArtista({
    required String imagen,
    required double width,
    required double height,
  }) {
    final esRemota =
        imagen.startsWith('http://') || imagen.startsWith('https://');

    if (esRemota) {
      return Image.network(
        imagen,
        width: width,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.person, size: 80, color: Colors.grey),
      );
    }

    return Image.asset(
      imagen,
      width: width,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.person, size: 80, color: Colors.grey),
    );
  }

  Widget _imagenCancion({required String imagen, double size = 50}) {
    final esRemota =
        imagen.startsWith('http://') || imagen.startsWith('https://');

    final fallback = Container(
      width: size,
      height: size,
      color: Colors.green.shade100,
      child: const Icon(Icons.music_note, color: Colors.green),
    );

    if (imagen.isEmpty) return fallback;

    if (esRemota) {
      return Image.network(
        imagen,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    return Image.asset(
      imagen,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  void _abrirAlbum(
    BuildContext context,
    String nombreAlbum,
    List<Cancion> cancionesAlbum,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AlbumDetailScreen(
          artista: widget.artist.nombre,
          nombreAlbum: nombreAlbum,
          canciones: cancionesAlbum,
        ),
      ),
    );
  }

  Widget _tarjetaCancion(
    BuildContext context,
    List<Cancion> canciones,
    int indice,
  ) {
    final cancion = canciones[indice];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 2,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: _imagenCancion(imagen: cancion.imagen),
        ),
        title: Text(
          cancion.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          cancion.artista,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Agregar a playlist',
              icon: const Icon(
                Icons.playlist_add,
                color: Colors.green,
                size: 30,
              ),
              onPressed: () {
                mostrarAgregarAPlaylistDialog(
                  context: context,
                  audio: cancion.audio,
                  tituloCancion: cancion.titulo,
                );
              },
            ),
            const Icon(Icons.play_circle_fill, color: Colors.green, size: 32),
          ],
        ),
        onTap: () => _reproducirCancion(context, canciones, indice),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nombreArtista = widget.artist.nombre.trim().toLowerCase();

    final canciones = CatalogoMusicRepository.instance.canciones
        .where(
          (cancion) => cancion.artista.trim().toLowerCase() == nombreArtista,
        )
        .toList();

    final albumes = <String, List<Cancion>>{};

    for (final cancion in canciones) {
      final albumId = cancion.albumId?.trim() ?? '';

      if (cancion.tipo == 'album' && albumId.isNotEmpty) {
        albumes.putIfAbsent(albumId, () => []).add(cancion);
      }
    }

    final sencillos = canciones.where((cancion) {
      final albumId = cancion.albumId?.trim() ?? '';
      return cancion.tipo != 'album' || albumId.isEmpty;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F7),
      appBar: AppBar(title: Text(widget.artist.nombre)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 145,
                    height: 145,
                    color: Colors.white,
                    child: _imagenArtista(
                      imagen: widget.artist.imagen,
                      width: 145,
                      height: 145,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.artist.nombre,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.music_note, size: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.artist.genero,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${widget.artist.estado}, ${widget.artist.pais}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${canciones.length} ${canciones.length == 1 ? 'canción' : 'canciones'}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            if (canciones.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Este artista todavía no tiene canciones disponibles.',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              ),

            if (albumes.isNotEmpty) ...[
              const Text(
                'Álbumes',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: albumes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final albumId = albumes.keys.elementAt(index);
                  final pistas = albumes[albumId]!;
                  final primeraCancion = pistas.first;
                  final nombreAlbum =
                      primeraCancion.album?.trim().isNotEmpty == true
                      ? primeraCancion.album!.trim()
                      : 'Álbum';

                  return Card(
                    clipBehavior: Clip.antiAlias,
                    elevation: 2,
                    child: InkWell(
                      onTap: () => _abrirAlbum(context, nombreAlbum, pistas),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                              width: double.infinity,
                              child: SizedBox.expand(
                                child: _imagenCancion(
                                  imagen: primeraCancion.imagen,
                                  size: 180,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombreAlbum,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${pistas.length} ${pistas.length == 1 ? 'canción' : 'canciones'}',
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
            ],

            if (sencillos.isNotEmpty) ...[
              const Text(
                'Sencillos',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...sencillos.asMap().entries.map(
                (entrada) => _tarjetaCancion(context, sencillos, entrada.key),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 12),
            const Text(
              'Biografía',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              widget.artist.descripcion,
              style: const TextStyle(fontSize: 16, height: 1.6),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class _AlbumDetailScreen extends StatelessWidget {
  final String artista;
  final String nombreAlbum;
  final List<Cancion> canciones;

  const _AlbumDetailScreen({
    required this.artista,
    required this.nombreAlbum,
    required this.canciones,
  });

  Widget _imagen(String imagen) {
    final esRemota =
        imagen.startsWith('http://') || imagen.startsWith('https://');

    final fallback = Container(
      width: 50,
      height: 50,
      color: Colors.green.shade100,
      child: const Icon(Icons.music_note, color: Colors.green),
    );

    if (imagen.isEmpty) return fallback;

    if (esRemota) {
      return Image.network(
        imagen,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    return Image.asset(
      imagen,
      width: 50,
      height: 50,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  Future<void> _reproducir(BuildContext context, int indice) async {
    final cancion = canciones[indice];

    AudioPlayerService.instance.cargarCola(canciones, indice);

    await AudioPlayerService.instance.play(
      audio: cancion.audio,
      tituloCancion: cancion.titulo,
      artistaCancion: cancion.artista,
      imagenCancion: cancion.imagen,
    );

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PlayerPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F7),
      appBar: AppBar(title: Text(nombreAlbum)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            artista,
            style: const TextStyle(
              fontSize: 18,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${canciones.length} ${canciones.length == 1 ? 'canción' : 'canciones'}',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 12),
          ...canciones.asMap().entries.map((entrada) {
            final indice = entrada.key;
            final cancion = entrada.value;

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 2,
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _imagen(cancion.imagen),
                ),
                title: Text(
                  cancion.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(artista),
                trailing: IconButton(
                  tooltip: 'Agregar a playlist',
                  icon: const Icon(
                    Icons.playlist_add,
                    color: Colors.green,
                    size: 30,
                  ),
                  onPressed: () {
                    mostrarAgregarAPlaylistDialog(
                      context: context,
                      audio: cancion.audio,
                      tituloCancion: cancion.titulo,
                    );
                  },
                ),
                onTap: () => _reproducir(context, indice),
              ),
            );
          }),
        ],
      ),
    );
  }
}

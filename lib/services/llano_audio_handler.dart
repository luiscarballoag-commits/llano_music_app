import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class LlanoAudioHandler extends BaseAudioHandler with SeekHandler {
  LlanoAudioHandler();

  Future<void> Function()? onPlay;
  Future<void> Function()? onPause;
  Future<void> Function(Duration position)? onSeek;
  Future<void> Function()? onStop;
  Future<void> Function()? onPrevious;
  Future<void> Function()? onNext;

  bool _esRadio = false;

  static const String _portadaPredeterminada =
      'assets/images/logo/logo_llano_music.png';

  Future<Uri?> _obtenerPortadaUri(String imagen) async {
    final ruta = imagen.trim();
    if (ruta.isEmpty) return null;

    final uri = Uri.tryParse(ruta);

    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return uri;
    }

    if (!ruta.startsWith('assets/')) return null;

    try {
      final directorio = await getTemporaryDirectory();
      final nombreSeguro = ruta.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final archivo = File('${directorio.path}/portada_$nombreSeguro');

      if (!await archivo.exists() || await archivo.length() == 0) {
        final datos = await rootBundle.load(ruta);
        await archivo.writeAsBytes(
          datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
          flush: true,
        );
      }

      return archivo.uri;
    } catch (_) {
      if (ruta == _portadaPredeterminada) return null;
      return _obtenerPortadaUri(_portadaPredeterminada);
    }
  }

  Future<void> actualizarCancion({
    required String audio,
    required String titulo,
    required String artista,
    required String imagen,
  }) async {
    _esRadio = false;

    final artUri = await _obtenerPortadaUri(imagen);

    mediaItem.add(
      MediaItem(
        id: audio,
        title: titulo,
        artist: artista,
        artUri: artUri,
      ),
    );
  }

  Future<void> actualizarRadio({
    required String url,
    required String nombre,
    required String imagen,
  }) async {
    _esRadio = true;

    final artUri = await _obtenerPortadaUri(imagen);

    mediaItem.add(
      MediaItem(
        id: url,
        title: nombre,
        artist: 'Radio en vivo',
        artUri: artUri,
        extras: const {'tipo': 'radio'},
      ),
    );
  }

  void marcarCargando() {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.loading,
        updatePosition: Duration.zero,
      ),
    );
  }

  void actualizarEstado({
    required bool reproduciendo,
    required Duration posicion,
    required Duration duracion,
  }) {
    final item = mediaItem.value;

    if (!_esRadio && item != null && item.duration != duracion) {
      mediaItem.add(item.copyWith(duration: duracion));
    }

    final controls = _esRadio
        ? [
            reproduciendo ? MediaControl.pause : MediaControl.play,
          ]
        : [
            MediaControl.skipToPrevious,
            reproduciendo ? MediaControl.pause : MediaControl.play,
            MediaControl.skipToNext,
          ];

    playbackState.add(
      playbackState.value.copyWith(
        controls: controls,
        androidCompactActionIndices: _esRadio
            ? const [0]
            : const [0, 1, 2],
        playing: reproduciendo,
        processingState: AudioProcessingState.ready,
        updatePosition: posicion,
      ),
    );
  }

  void marcarDetenido() {
    _esRadio = false;
    mediaItem.add(null);

    playbackState.add(
      playbackState.value.copyWith(
        controls: const [],
        androidCompactActionIndices: const [],
        playing: false,
        processingState: AudioProcessingState.idle,
        updatePosition: Duration.zero,
      ),
    );
  }

  void marcarCompletado() {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.completed,
      ),
    );
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name == 'cargarCancion') {
      await actualizarCancion(
        audio: extras?['audio'] as String? ?? '',
        titulo: extras?['titulo'] as String? ?? '',
        artista: extras?['artista'] as String? ?? '',
        imagen: extras?['imagen'] as String? ?? '',
      );
      return;
    }

    if (name == 'cargarRadio') {
      await actualizarRadio(
        url: extras?['url'] as String? ?? '',
        nombre: extras?['nombre'] as String? ?? '',
        imagen: extras?['imagen'] as String? ?? '',
      );
      return;
    }

    return super.customAction(name, extras);
  }

  @override
  Future<void> play() async {
    await onPlay?.call();
  }

  @override
  Future<void> pause() async {
    await onPause?.call();
  }

  @override
  Future<void> seek(Duration position) async {
    if (!_esRadio) {
      await onSeek?.call(position);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (!_esRadio) {
      await onPrevious?.call();
    }
  }

  @override
  Future<void> skipToNext() async {
    if (!_esRadio) {
      await onNext?.call();
    }
  }

  @override
  Future<void> stop() async {
    await onStop?.call();
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.idle,
        updatePosition: Duration.zero,
      ),
    );
  }
}

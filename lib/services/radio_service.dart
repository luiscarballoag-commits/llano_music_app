import 'package:flutter/foundation.dart';
import 'audio_player_service.dart';

class RadioService extends ChangeNotifier {
  RadioService._() {
    AudioPlayerService.instance.addListener(_sincronizarEstado);
  }

  static final RadioService instance = RadioService._();

  final AudioPlayerService _audioService = AudioPlayerService.instance;

  bool reproduciendo = false;
  String nombre = "";
  String? ultimoError;

  void _sincronizarEstado() {
    reproduciendo =
        _audioService.radioActiva && _audioService.reproduciendo;

    notifyListeners();
  }

  Future<void> reproducir({
    required String url,
    required String nombre,
    required String imagen,
  }) async {
    try {
      ultimoError = null;
      this.nombre = nombre;

      await _audioService.playRadio(
        url: url,
        nombre: nombre,
        imagenRadio: imagen,
      );

      reproduciendo =
          _audioService.radioActiva && _audioService.reproduciendo;

      if (!reproduciendo) {
        ultimoError = 'No se pudo iniciar la emisora.';
      }

      notifyListeners();
    } catch (e) {
      reproduciendo = false;
      ultimoError = e.toString();

      debugPrint('ERROR REPRODUCIENDO RADIO: $e');

      notifyListeners();
    }
  }

  Future<void> detener() async {
    try {
      if (_audioService.radioActiva) {
        await _audioService.stop();
      }
    } catch (e) {
      debugPrint('Error deteniendo radio: $e');
    }

    reproduciendo = false;
    nombre = "";
    notifyListeners();
  }
}

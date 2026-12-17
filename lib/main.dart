import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_chrome_cast/cast_context.dart';
import 'package:flutter_chrome_cast/entities.dart';
import 'package:flutter_chrome_cast/models/android/android_cast_options.dart';

import 'home_page.dart';
import 'theme/app_theme.dart';
import 'services/playlist_service.dart';
import 'services/novedades_service.dart';
import 'repositories/catalogo_music_repository.dart';
import 'services/analytics_service.dart';
import 'services/licencia_service.dart';
import 'widgets/actualizacion_obligatoria.dart';
import 'services/premium_storage_service.dart';
import 'screens/activar_premium_screen.dart';
import 'services/llano_audio_handler.dart';
import 'services/audio_player_service.dart';

Future<void> _inicializarGoogleCast() async {
  const appId = GoogleCastDiscoveryCriteria.kDefaultApplicationId;

  if (Platform.isAndroid) {
    final options = GoogleCastOptionsAndroid(
      appId: appId,
      stopCastingOnAppTerminated: false,
    );

    GoogleCastContext.instance.setSharedInstanceWithOptions(options);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final audioHandler = await AudioService.init<LlanoAudioHandler>(
    builder: () => LlanoAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.llanomusic.audio',
      androidNotificationChannelName: 'Llano Music',
      androidNotificationOngoing: true,
    ),
  );

  AudioPlayerService.instance.audioHandler = audioHandler;
  audioHandler.onPlay = AudioPlayerService.instance.resume;
  audioHandler.onPause = AudioPlayerService.instance.pause;
  audioHandler.onSeek = AudioPlayerService.instance.seek;
  audioHandler.onStop = AudioPlayerService.instance.stop;
  audioHandler.onPrevious = AudioPlayerService.instance.anterior;
  audioHandler.onNext = AudioPlayerService.instance.siguiente;

  await Firebase.initializeApp();

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  await AnalyticsService.instance.logAppOpen();
  await AnalyticsService.logAppVersion();

  await Hive.initFlutter();

  await Hive.openBox('favorites');

  await PlaylistService.instance.inicializar();

  await NovedadesService.instance.inicializar();

  // Determinar el estado Premium sin confundir errores con cuentas gratuitas.
  var estadoAvisoPremium = 'error';
  var premiumActivo = false;

  try {
    final token = await PremiumStorageService.instance.obtenerTokenSesion();

    if (token == null || token.trim().isEmpty) {
      estadoAvisoPremium = 'gratuita';
    } else {
      final licencia = await LicenciaService.instance.verificarSesion();

      if (licencia['ok'] == true && licencia['estado'] == 'activa') {
        estadoAvisoPremium = 'activa';
        premiumActivo = true;
      } else if (licencia['estado'] == 'vencida') {
        estadoAvisoPremium = 'vencida';
      }
      // Los demás estados no se presentan como cuenta gratuita.
    }
  } catch (_) {
    // Un error de conexión o almacenamiento no altera la sesión.
  }

  CatalogoMusicRepository.instance.establecerPremiumActivo(premiumActivo);

  if (premiumActivo) {
    try {
      await CatalogoMusicRepository.instance.cargarCatalogoRemoto();
    } catch (_) {
      // Un fallo del catálogo remoto no invalida una licencia activa.
    }
  }

  await _inicializarGoogleCast();

  runApp(LlanoMusicApp(estadoAvisoPremium: estadoAvisoPremium));
}

class LlanoMusicApp extends StatelessWidget {
  final String estadoAvisoPremium;

  const LlanoMusicApp({super.key, required this.estadoAvisoPremium});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Llano Music',
      theme: AppTheme.lightTheme,
      home: ActualizacionObligatoria(
        child: _AvisoBienvenidaPremium(
          estadoAviso: estadoAvisoPremium,
          child: const HomePage(),
        ),
      ),
    );
  }
}

class _AvisoBienvenidaPremium extends StatefulWidget {
  final String estadoAviso;
  final Widget child;

  const _AvisoBienvenidaPremium({
    required this.estadoAviso,
    required this.child,
  });

  @override
  State<_AvisoBienvenidaPremium> createState() =>
      _AvisoBienvenidaPremiumState();
}

class _AvisoBienvenidaPremiumState extends State<_AvisoBienvenidaPremium> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.estadoAviso != 'error') {
        _mostrarAviso();
      }
    });
  }

  Future<void> _abrirActivacion(BuildContext dialogContext) async {
    Navigator.of(dialogContext).pop();
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ActivarPremiumScreen()));
  }

  Widget _plan(String duracion, String precio) {
    const dorado = Color(0xFFDDB85A);

    return Container(
      width: 105,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF245238),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: dorado.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Text(
            duracion,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            precio,
            style: const TextStyle(
              color: dorado,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _mostrarAviso() async {
    const verdeOscuro = Color(0xFF173D2B);
    const verdeLlanoMusic = Color(0xFF2E7D32);
    const dorado = Color(0xFFDDB85A);

    final activa = widget.estadoAviso == 'activa';
    final vencida = widget.estadoAviso == 'vencida';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: verdeOscuro,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: dorado, width: 1.5),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: verdeLlanoMusic.withValues(alpha: 0.28),
                    shape: BoxShape.circle,
                    border: Border.all(color: dorado, width: 1.5),
                  ),
                  child: Icon(
                    activa ? Icons.workspace_premium : Icons.music_note,
                    color: dorado,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  activa
                      ? '¡Bienvenido a\nLlanoMusic Premium!'
                      : vencida
                      ? '¡Tu Premium ha vencido!'
                      : '¡Disfruta LlanoMusic Premium!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: dorado,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  activa
                      ? 'Tu licencia Premium está activa. '
                            'Disfruta de tu música llanera y de todo tu catálogo.'
                      : vencida
                      ? 'Tu período Premium ha finalizado. '
                            'Renueva tu suscripción para seguir disfrutando '
                            'de todos los beneficios.'
                      : 'Activa LlanoMusic Premium y disfruta '
                            'de tu música llanera y de todos sus beneficios.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                if (!activa) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'ELIGE TU PLAN',
                    style: TextStyle(
                      color: dorado,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _plan('30 días', r'$2'),
                      _plan('3 meses', r'$5'),
                      _plan('6 meses', r'$10'),
                      _plan('1 año', r'$20'),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: activa
                        ? () => Navigator.of(dialogContext).pop()
                        : () => _abrirActivacion(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: verdeLlanoMusic,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: dorado, width: 1),
                      ),
                    ),
                    child: Text(
                      activa
                          ? 'CONTINUAR'
                          : vencida
                          ? 'RENOVAR PREMIUM'
                          : 'ACTIVAR PREMIUM',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                if (!activa) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: dorado.withValues(alpha: 0.7)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'CONTINUAR GRATIS',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

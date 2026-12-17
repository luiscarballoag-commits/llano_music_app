import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/verificar_version_service.dart';

class ActualizacionObligatoria extends StatefulWidget {
  final Widget child;

  const ActualizacionObligatoria({super.key, required this.child});

  @override
  State<ActualizacionObligatoria> createState() =>
      _ActualizacionObligatoriaState();
}

class _ActualizacionObligatoriaState extends State<ActualizacionObligatoria> {
  bool _requiereActualizacion = false;
  bool _verificando = true;
  String _versionDisponible = '';
  String _mensaje =
      'Hay una nueva versión de Llano Music disponible. Actualiza para continuar.';
  String _urlDescarga =
      'https://github.com/luiscarballoag-commits/llano_music_app/releases/latest';

  @override
  void initState() {
    super.initState();
    _verificarVersion();
  }

  Future<void> _verificarVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final buildInstalado = int.tryParse(info.buildNumber);

      if (buildInstalado == null) return;

      final configuracion = await VerificarVersionService.instance
          .consultarVersion();

      if (configuracion == null) return;

      final buildMinimo = int.tryParse(
        configuracion['minimum_build']?.toString() ?? '',
      );

      if (buildMinimo == null) return;

      final requiere = buildInstalado < buildMinimo;

      if (!mounted) return;

      setState(() {
        _requiereActualizacion = requiere;
        _versionDisponible = configuracion['latest_version']?.toString() ?? '';
        _mensaje = configuracion['message']?.toString() ?? _mensaje;
        _urlDescarga =
            configuracion['download_url']?.toString() ?? _urlDescarga;
      });
    } catch (_) {
      // Si falla la consulta, la aplicación continúa funcionando.
    } finally {
      if (mounted) {
        setState(() => _verificando = false);
      }
    }
  }

  Future<void> _abrirDescarga() async {
    final uri = Uri.tryParse(_urlDescarga);

    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir el enlace de actualización.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_verificando) {
      return const Scaffold(
        backgroundColor: Color(0xFF173D2B),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFDDB85A)),
        ),
      );
    }

    if (!_requiereActualizacion) {
      return widget.child;
    }

    const verdeOscuro = Color(0xFF173D2B);
    const verde = Color(0xFF2E7D32);
    const dorado = Color(0xFFDDB85A);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: verdeOscuro,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.system_update_alt_rounded,
                    color: dorado,
                    size: 88,
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'ACTUALIZACIÓN OBLIGATORIA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: dorado,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _mensaje,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                  if (_versionDisponible.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Nueva versión: $_versionDisponible',
                      style: const TextStyle(
                        color: dorado,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _abrirDescarga,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('ACTUALIZAR AHORA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: verde,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: dorado, width: 1.2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

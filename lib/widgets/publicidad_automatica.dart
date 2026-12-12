import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/publicidad_remota_service.dart';
import 'panel_publicidad.dart';

class PublicidadAutomatica extends StatefulWidget {
  final String ubicacion;

  const PublicidadAutomatica({super.key, required this.ubicacion});

  @override
  State<PublicidadAutomatica> createState() => _PublicidadAutomaticaState();
}

class _PublicidadAutomaticaState extends State<PublicidadAutomatica> {
  List<Map<String, dynamic>> _publicidades = [];
  int _indiceActual = 0;
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    _cargarPublicidades();
  }

  Future<void> _cargarPublicidades() async {
    try {
      final publicidades = await PublicidadRemotaService.instance
          .cargarPublicidades();

      final filtradas = publicidades.where((anuncio) {
        final ubicacionAnuncio =
            anuncio['ubicacion']?.toString().trim().toLowerCase() ?? 'todos';
        return ubicacionAnuncio == 'todos' ||
            ubicacionAnuncio == widget.ubicacion.toLowerCase();
      }).toList();

      if (!mounted || filtradas.isEmpty) return;

      setState(() {
        _publicidades = filtradas;
        _indiceActual = 0;
      });

      _programarRotacion();
    } catch (_) {
      // Si no hay conexión o falla la descarga, no se muestra el panel.
    }
  }

  void _programarRotacion() {
    _temporizador?.cancel();

    if (_publicidades.length <= 1) return;

    final duracion = (_publicidades[_indiceActual]['duracion'] as int?) ?? 15;

    _temporizador = Timer(Duration(seconds: duracion < 5 ? 5 : duracion), () {
      if (!mounted) return;

      setState(() {
        _indiceActual = (_indiceActual + 1) % _publicidades.length;
      });

      _programarRotacion();
    });
  }

  Future<void> _abrirEnlace() async {
    final enlace =
        _publicidades[_indiceActual]['enlace']?.toString().trim() ?? '';

    if (enlace.isEmpty) return;

    final uri = Uri.tryParse(enlace);

    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_publicidades.isEmpty) {
      return const SizedBox.shrink();
    }

    final publicidad = _publicidades[_indiceActual];

    final logo = publicidad['logo']?.toString().trim() ?? '';
    final mensaje = publicidad['mensaje']?.toString().trim() ?? '';
    final enlace = publicidad['enlace']?.toString().trim() ?? '';

    return PanelPublicidad(
      logoUrl: logo.isEmpty ? null : logo,
      mensaje: mensaje,
      onTap: enlace.isEmpty ? null : _abrirEnlace,
    );
  }
}

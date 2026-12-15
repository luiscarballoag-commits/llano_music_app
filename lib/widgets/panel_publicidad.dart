import 'package:flutter/material.dart';

class PanelPublicidad extends StatelessWidget {
  final String? logoUrl;
  final String mensaje;
  final VoidCallback? onTap;

  const PanelPublicidad({
    super.key,
    this.logoUrl,
    this.mensaje = 'ESPACIO PUBLICITARIO • Promociona aquí tu empresa',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF104D2A), Color(0xFF167A3F)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: logoUrl != null && logoUrl!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              logoUrl!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.business,
                                color: Color(0xFF167A3F),
                                size: 30,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.business,
                            color: Color(0xFF167A3F),
                            size: 30,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _MensajeDesplazable(mensaje: mensaje)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MensajeDesplazable extends StatefulWidget {
  final String mensaje;

  const _MensajeDesplazable({required this.mensaje});

  @override
  State<_MensajeDesplazable> createState() => _MensajeDesplazableState();
}

class _MensajeDesplazableState extends State<_MensajeDesplazable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _estilo = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  double? _anchoAnterior;
  double? _anchoTextoAnterior;
  bool _configuracionPendiente = false;
  double? _anchoPendiente;
  double? _anchoTextoPendiente;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
  }

  @override
  void didUpdateWidget(covariant _MensajeDesplazable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mensaje != widget.mensaje) {
      _anchoAnterior = null;
      _anchoTextoAnterior = null;
      _controller
        ..stop()
        ..value = 0;
    }
  }

  void _configurarAnimacion(double ancho, double anchoTexto) {
    if (_anchoAnterior == ancho && _anchoTextoAnterior == anchoTexto) {
      return;
    }

    _anchoAnterior = ancho;
    _anchoTextoAnterior = anchoTexto;
    _anchoPendiente = ancho;
    _anchoTextoPendiente = anchoTexto;

    if (_configuracionPendiente) return;
    _configuracionPendiente = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _configuracionPendiente = false;
      if (!mounted) return;

      final anchoActual = _anchoPendiente;
      final textoActual = _anchoTextoPendiente;

      if (anchoActual == null || textoActual == null) return;

      final recorrido = anchoActual + textoActual;
      final milisegundos = (recorrido / 30 * 1000)
          .round()
          .clamp(10000, 180000)
          .toInt();

      _controller
        ..stop()
        ..duration = Duration(milliseconds: milisegundos)
        ..repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.mensaje, style: _estilo),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();

        final ancho = constraints.maxWidth;
        final anchoTexto = painter.width;
        final recorrido = ancho + anchoTexto;

        _configurarAnimacion(ancho, anchoTexto);

        return ClipRect(
          child: SizedBox(
            height: 28,
            width: ancho,
            child: AnimatedBuilder(
              animation: _controller,
              child: SizedBox(
                width: anchoTexto,
                child: Text(
                  widget.mensaje,
                  style: _estilo,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                ),
              ),
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(ancho - recorrido * _controller.value, 0),
                  child: child,
                );
              },
            ),
          ),
        );
      },
    );
  }
}

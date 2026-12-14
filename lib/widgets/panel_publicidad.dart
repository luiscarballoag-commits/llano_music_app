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
  Duration? _duracionConfigurada;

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
      _duracionConfigurada = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const estilo = TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );

    const separacion = 40.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.mensaje, style: estilo),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

        final anchoTexto = painter.width;
        final periodo = anchoTexto + separacion;

        final milisegundos = (periodo / 40 * 1000)
            .round()
            .clamp(8000, 90000)
            .toInt();

        final nuevaDuracion = Duration(milliseconds: milisegundos);

        if (_duracionConfigurada != nuevaDuracion) {
          _duracionConfigurada = nuevaDuracion;
          _controller.duration = nuevaDuracion;
          _controller.repeat();
        }

        Widget texto() {
          return SizedBox(
            width: anchoTexto,
            child: Text(
              widget.mensaje,
              style: estilo,
              maxLines: 1,
              softWrap: false,
            ),
          );
        }

        return ClipRect(
          child: SizedBox(
            height: 28,
            width: constraints.maxWidth,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(-periodo * _controller.value, 0),
                  child: child,
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  texto(),
                  const SizedBox(width: separacion),
                  texto(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

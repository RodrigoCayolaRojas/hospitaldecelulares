import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Sección visual con título resaltado y contenido dentro de una Card blanca.
/// Reutilizable en Recepción, Dashboard y Detalle.
class SeccionCard extends StatelessWidget {
  final String titulo;
  final IconData? icono;
  final Widget child;
  final EdgeInsets padding;

  const SeccionCard({
    super.key,
    required this.titulo,
    this.icono,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icono != null) ...[
                  Icon(icono, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                ],
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

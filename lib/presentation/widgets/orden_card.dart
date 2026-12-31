import 'package:flutter/material.dart';
import '../../domain/models.dart';
import 'estado_badge.dart';
import '../../core/theme/app_colors.dart';

class OrdenCard extends StatelessWidget {
  final OrdenDeReparacion orden;
  final VoidCallback onDetalle;
  final VoidCallback onActualizar;

  const OrdenCard({
    super.key,
    required this.orden,
    required this.onDetalle,
    required this.onActualizar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Miniatura del dispositivo
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 70,
                    height: 70,
                    color: AppColors.surfaceVariant,
                    child: orden.dispositivo.urlImagen != null
                        ? Image.network(orden.dispositivo.urlImagen!, fit: BoxFit.cover)
                        : const Icon(Icons.devices, color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),
                // Info Principal
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#${orden.id} - ${orden.cliente.nombreCompleto}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          UrgenciaBadge(urgencia: orden.nivelUrgencia),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        orden.dispositivo.descripcion,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      EstadoBadge(estado: orden.estado),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDetalle,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('VER DETALLES'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: onActualizar,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('ACTUALIZAR'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

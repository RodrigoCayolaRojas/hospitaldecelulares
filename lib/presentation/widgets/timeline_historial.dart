import 'package:flutter/material.dart';
import '../../domain/models.dart';
import '../../core/theme/app_colors.dart';

/// Widget de Línea de Tiempo simple para mostrar el historial de estados.
class TimelineHistorial extends StatelessWidget {
  final List<EventoHistorial> eventos;

  const TimelineHistorial({super.key, required this.eventos});

  @override
  Widget build(BuildContext context) {
    if (eventos.isEmpty) {
      return const Text('No hay historial disponible', 
        style: TextStyle(color: AppColors.textSecondary, fontStyle: FontStyle.italic));
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: eventos.length,
      itemBuilder: (context, index) {
        final evento = eventos[index];
        final isLast = index == eventos.length - 1;
        // Convierte el nombre interno "listo" -> "Listo" legible.
        final estadoLegible =
            EstadoOrden.fromJson(evento.estado).displayName;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const Icon(Icons.circle, size: 16, color: AppColors.primary),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: AppColors.border,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        estadoLegible,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        evento.fecha.toString().split(' ')[0],
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      if (evento.nota != null)
                        Text(
                          evento.nota!,
                          style: const TextStyle(fontSize: 13),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import '../../domain/enums.dart';

/// Badge dinámico para mostrar el Estado de la orden (Amarillo, Verde, etc).
class EstadoBadge extends StatelessWidget {
  final EstadoOrden estado;
  const EstadoBadge({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: estado.color.withAlpha(51),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: estado.color, width: 1),
      ),
      child: Text(
        estado.displayName.toUpperCase(),
        style: TextStyle(
          color: estado.color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Badge dinámico para mostrar la Urgencia (Rojo para Urgente).
class UrgenciaBadge extends StatelessWidget {
  final NivelUrgencia urgencia;
  const UrgenciaBadge({super.key, required this.urgencia});

  @override
  Widget build(BuildContext context) {
    if (urgencia == NivelUrgencia.normal) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: urgencia.color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        urgencia.displayName.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

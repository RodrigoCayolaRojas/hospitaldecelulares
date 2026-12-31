import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Tarjeta miniatura de una foto de evidencia. Acepta un File local (recién
/// tomada) o un URL (foto anterior ya subida). Si no puede cargar, muestra
/// el ícono de placeholder.
class MiniaturaFoto extends StatelessWidget {
  final File? file;
  final String? url;
  final VoidCallback? onEliminar;

  const MiniaturaFoto({
    super.key,
    this.file,
    this.url,
    this.onEliminar,
  }) : assert(file != null || url != null,
            'MiniaturaFoto requiere file o url');

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              color: AppColors.surfaceVariant,
              child: file != null
                  ? Image.file(file!, fit: BoxFit.cover, width: 96, height: 96)
                  : Image.network(
                      url!,
                      fit: BoxFit.cover,
                      width: 96,
                      height: 96,
                      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 30),
                      loadingBuilder: (context, child, progress) =>
                          progress == null ? child : _loading(),
                    ),
            ),
          ),
          if (onEliminar != null)
            Positioned(
              right: 2,
              top: 2,
              child: GestureDetector(
                onTap: onEliminar,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black87,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _loading() => const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
}

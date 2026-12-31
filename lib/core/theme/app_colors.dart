import 'package:flutter/material.dart';

/// Paleta corporativa de "Hospital de Celulares".
/// Azul = primario, Blanco = superficie, Magenta = acción principal.
class AppColors {
  AppColors._();

  // Azules (App bar, fondos principales)
  static const primary = Color(0xFF1E40AF);     // azul 800
  static const primaryDark = Color(0xFF1E3A8A); // azul 900
  static const primaryLight = Color(0xFF3B82F6); // azul 500
  static const background = Color(0xFFF1F5F9);  // slate 100

  // Superficies (Tarjetas)
  static const surface = Colors.white;
  static const surfaceVariant = Color(0xFFF8FAFC); // slate 50

  // Acción principal (Púrpura/Magenta)
  static const accent = Color(0xFFD946EF);       // fuchsia 500
  static const accentDark = Color(0xFFA21CAF);   // fuchsia 700
  static const accentLight = Color(0xFFF5D0FE);   // fuchsia 200

  // Texto
  static const textPrimary = Color(0xFF0F172A);  // slate 900
  static const textSecondary = Color(0xFF64748B); // slate 500
  static const textOnPrimary = Colors.white;

  // Estados
  static const border = Color(0xFFE2E8F0);        // slate 200
  static const error = Color(0xFFDC2626);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
}

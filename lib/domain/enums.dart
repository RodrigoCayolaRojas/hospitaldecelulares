import 'package:flutter/material.dart';

/// Estado por el que pasa una orden dentro del taller.
enum EstadoOrden {
  enDiagnostico,
  enReparacion,
  listo,
  entregado;

  /// Etiqueta legible para mostrar en la UI.
  String get displayName {
    switch (this) {
      case EstadoOrden.enDiagnostico:
        return 'En Diagnóstico';
      case EstadoOrden.enReparacion:
        return 'En Reparación';
      case EstadoOrden.listo:
        return 'Listo';
      case EstadoOrden.entregado:
        return 'Entregado';
    }
  }

  /// Color corporativo asociado al estado (para badges).
  Color get color {
    switch (this) {
      case EstadoOrden.enDiagnostico:
        return const Color(0xFFF59E0B); // ámbar
      case EstadoOrden.enReparacion:
        return const Color(0xFF3B82F6); // azul
      case EstadoOrden.listo:
        return const Color(0xFF10B981); // verde
      case EstadoOrden.entregado:
        return const Color(0xFF6B7280); // gris
    }
  }

  /// Serialización: usamos el nombre del enum para no acoplarnos a i18n.
  String toJson() => name;

  /// Deserialización segura: si el backend manda un valor desconocido,
  /// caemos a `enDiagnostico` en lugar de romper la app.
  static EstadoOrden fromJson(String? value) {
    if (value == null) return EstadoOrden.enDiagnostico;
    return EstadoOrden.values.firstWhere(
      (e) => e.name == value,
      orElse: () => EstadoOrden.enDiagnostico,
    );
  }
}

/// Prioridad con la que el taller debe tratar la orden.
enum NivelUrgencia {
  normal,
  urgente;

  String get displayName {
    switch (this) {
      case NivelUrgencia.normal:
        return 'Normal';
      case NivelUrgencia.urgente:
        return 'Urgente';
    }
  }

  Color get color {
    switch (this) {
      case NivelUrgencia.normal:
        return const Color(0xFF3B82F6); // azul
      case NivelUrgencia.urgente:
        return const Color(0xFFDC2626); // rojo
    }
  }

  String toJson() => name;

  static NivelUrgencia fromJson(String? value) {
    if (value == null) return NivelUrgencia.normal;
    return NivelUrgencia.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NivelUrgencia.normal,
    );
  }
}

/// Tipo de dispositivo, usado en recepción y filtros del Dashboard.
enum TipoDispositivo {
  mobile,
  laptop,
  pc,
  parlante,
  impresora;

  /// Etiqueta legible en español para mostrar en la UI.
  String get displayName {
    switch (this) {
      case TipoDispositivo.mobile:
        return 'Teléfono';
      case TipoDispositivo.laptop:
        return 'Laptop';
      case TipoDispositivo.pc:
        return 'PC';
      case TipoDispositivo.parlante:
        return 'Parlante';
      case TipoDispositivo.impresora:
        return 'Impresora';
    }
  }

  /// Icono representativo del tipo de equipo.
  IconData get icono {
    switch (this) {
      case TipoDispositivo.mobile:
        return Icons.smartphone;
      case TipoDispositivo.laptop:
        return Icons.laptop;
      case TipoDispositivo.pc:
        return Icons.desktop_windows_outlined;
      case TipoDispositivo.parlante:
        return Icons.speaker_outlined;
      case TipoDispositivo.impresora:
        return Icons.print_outlined;
    }
  }

  String toJson() => name;

  static TipoDispositivo fromJson(String? value) {
    if (value == null) return TipoDispositivo.mobile;
    return TipoDispositivo.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TipoDispositivo.mobile,
    );
  }
}

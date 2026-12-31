import 'cliente.dart';
import 'dispositivo.dart';
import 'enums.dart';
import 'repuesto.dart';

/// Entidad raíz (Aggregate Root) del dominio del taller.
///
/// Una orden agrupa: cliente, dispositivo, problema reportado, evidencia
/// fotográfica, estado actual, historial de cambios, notas de diagnóstico,
/// repuestos usados y costo total.
class OrdenDeReparacion {
  final String id;
  final Cliente cliente;
  final Dispositivo dispositivo;
  final String problemaReportado;
  final List<String> urlsFotosEvidencia;
  final EstadoOrden estado;
  final NivelUrgencia nivelUrgencia;
  final List<EventoHistorial> historialDeEstados;
  final String? notasDiagnostico;
  final List<Repuesto> repuestosUtilizados;
  final double costoManoDeObra;
  final DateTime createdAt;

  OrdenDeReparacion({
    required this.id,
    required this.cliente,
    required this.dispositivo,
    required this.problemaReportado,
    List<String>? urlsFotosEvidencia,
    this.estado = EstadoOrden.enDiagnostico,
    this.nivelUrgencia = NivelUrgencia.normal,
    List<EventoHistorial>? historialDeEstados,
    this.notasDiagnostico,
    List<Repuesto>? repuestosUtilizados,
    this.costoManoDeObra = 0.0,
    DateTime? createdAt,
  })  : urlsFotosEvidencia = urlsFotosEvidencia ?? const [],
        historialDeEstados = historialDeEstados ?? const [],
        repuestosUtilizados = repuestosUtilizados ?? const [],
        createdAt = createdAt ?? DateTime.now();

  /// Subtotal de repuestos = suma(cantidad * precioUnitario).
  double get subtotalRepuestos =>
      repuestosUtilizados.fold(0.0, (acc, r) => acc + r.subtotal);

  /// Costo total a cobrar al cliente. Se calcula en runtime para no tener
  /// datos desincronizados en la BD.
  double get costoTotal => subtotalRepuestos + costoManoDeObra;

  /// ¿La foto principal de evidencia, si existe?
  String? get urlFotoPrincipal =>
      urlsFotosEvidencia.isEmpty ? null : urlsFotosEvidencia.first;

  factory OrdenDeReparacion.fromJson(Map<String, dynamic> json) {
    return OrdenDeReparacion(
      id: json['id'].toString(),
      cliente: Cliente.fromJson(json['cliente'] as Map<String, dynamic>),
      dispositivo: Dispositivo.fromJson(json['dispositivo'] as Map<String, dynamic>),
      problemaReportado: json['problemaReportado'] as String? ?? '',
      urlsFotosEvidencia: (json['urlsFotosEvidencia'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      estado: EstadoOrden.fromJson(json['estado'] as String?),
      nivelUrgencia: NivelUrgencia.fromJson(json['nivelUrgencia'] as String?),
      historialDeEstados: (json['historialDeEstados'] as List<dynamic>? ?? const [])
          .map((e) => EventoHistorial.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      notasDiagnostico: json['notasDiagnostico'] as String?,
      repuestosUtilizados: (json['repuestosUtilizados'] as List<dynamic>? ?? const [])
          .map((e) => Repuesto.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      costoManoDeObra: (json['costoManoDeObra'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cliente': cliente.toJson(),
        'dispositivo': dispositivo.toJson(),
        'problemaReportado': problemaReportado,
        'urlsFotosEvidencia': urlsFotosEvidencia,
        'estado': estado.toJson(),
        'nivelUrgencia': nivelUrgencia.toJson(),
        'historialDeEstados': historialDeEstados.map((e) => e.toJson()).toList(),
        'notasDiagnostico': notasDiagnostico,
        'repuestosUtilizados': repuestosUtilizados.map((r) => r.toJson()).toList(),
        'costoManoDeObra': costoManoDeObra,
        'costoTotal': costoTotal,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Crea una nueva orden con estado cambiado y un evento añadido al historial.
  /// Esto garantiza que el historial nunca se quede desincronizado del estado.
  OrdenDeReparacion cambiarEstado(
    EstadoOrden nuevoEstado, {
    String? nota,
    DateTime? fecha,
  }) {
    final evento = EventoHistorial(
      estado: nuevoEstado.name,
      fecha: fecha ?? DateTime.now(),
      nota: nota,
    );
    return copyWith(
      estado: nuevoEstado,
      historialDeEstados: [...historialDeEstados, evento],
    );
  }

  OrdenDeReparacion copyWith({
    String? id,
    Cliente? cliente,
    Dispositivo? dispositivo,
    String? problemaReportado,
    List<String>? urlsFotosEvidencia,
    EstadoOrden? estado,
    NivelUrgencia? nivelUrgencia,
    List<EventoHistorial>? historialDeEstados,
    String? notasDiagnostico,
    List<Repuesto>? repuestosUtilizados,
    double? costoManoDeObra,
    DateTime? createdAt,
  }) {
    return OrdenDeReparacion(
      id: id ?? this.id,
      cliente: cliente ?? this.cliente,
      dispositivo: dispositivo ?? this.dispositivo,
      problemaReportado: problemaReportado ?? this.problemaReportado,
      urlsFotosEvidencia: urlsFotosEvidencia ?? this.urlsFotosEvidencia,
      estado: estado ?? this.estado,
      nivelUrgencia: nivelUrgencia ?? this.nivelUrgencia,
      historialDeEstados: historialDeEstados ?? this.historialDeEstados,
      notasDiagnostico: notasDiagnostico ?? this.notasDiagnostico,
      repuestosUtilizados: repuestosUtilizados ?? this.repuestosUtilizados,
      costoManoDeObra: costoManoDeObra ?? this.costoManoDeObra,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'OrdenDeReparacion(#$id, cliente: ${cliente.nombreCompleto}, '
      'dispo: ${dispositivo.descripcion}, estado: $estado, total: \$$costoTotal)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrdenDeReparacion &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Repuesto utilizado en una reparación. Es línea de detalle del cobro.
class Repuesto {
  final String? id;
  final String nombre;
  final int cantidad;
  final double precioUnitario;

  const Repuesto({
    this.id,
    required this.nombre,
    this.cantidad = 1,
    this.precioUnitario = 0.0,
  });

  double get subtotal => cantidad * precioUnitario;

  factory Repuesto.fromJson(Map<String, dynamic> json) {
    return Repuesto(
      id: json['id']?.toString(),
      nombre: json['nombre'] as String? ?? '',
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 1,
      precioUnitario: (json['precioUnitario'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'nombre': nombre,
        'cantidad': cantidad,
        'precioUnitario': precioUnitario,
      };

  Repuesto copyWith({
    String? id,
    String? nombre,
    int? cantidad,
    double? precioUnitario,
  }) {
    return Repuesto(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
    );
  }
}

/// Entrada del historial de estados de una orden (timeline).
class EventoHistorial {
  final String? id;
  final EstadoOrdenRef estado;
  final DateTime fecha;
  final String? nota;

  const EventoHistorial({
    this.id,
    required this.estado,
    required this.fecha,
    this.nota,
  });

  factory EventoHistorial.fromJson(Map<String, dynamic> json) {
    return EventoHistorial(
      id: json['id']?.toString(),
      estado: estadoFromJson(json['estado'] as String?),
      fecha: DateTime.parse(json['fecha'] as String),
      nota: json['nota'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'estado': estadoToJson(estado),
        'fecha': fecha.toIso8601String(),
        if (nota != null) 'nota': nota,
      };
}

/// Alias de string para no importar el enum aquí arriba en la firma.
/// (Se resuelve en `orden_de_reparacion.dart`.)
typedef EstadoOrdenRef = String;

String estadoToJson(EstadoOrdenRef e) => e;
EstadoOrdenRef estadoFromJson(String? e) => e ?? 'enDiagnostico';

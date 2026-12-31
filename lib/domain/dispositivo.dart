import 'enums.dart';

/// Equipo entregado para diagnóstico o reparación.
class Dispositivo {
  final String? id;
  final String marca;
  final String modelo;
  final String imeiOCodigoBarras;
  final TipoDispositivo tipo;
  /// URL de la imagen de referencia (foto de stock del modelo).
  final String? urlImagen;

  const Dispositivo({
    this.id,
    required this.marca,
    required this.modelo,
    required this.imeiOCodigoBarras,
    this.tipo = TipoDispositivo.mobile,
    this.urlImagen,
  });

  factory Dispositivo.fromJson(Map<String, dynamic> json) {
    return Dispositivo(
      id: json['id']?.toString(),
      marca: json['marca'] as String? ?? '',
      modelo: json['modelo'] as String? ?? '',
      imeiOCodigoBarras: json['imeiOCodigoBarras'] as String? ?? '',
      tipo: TipoDispositivo.fromJson(json['tipo'] as String?),
      urlImagen: json['urlImagen'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'marca': marca,
        'modelo': modelo,
        'imeiOCodigoBarras': imeiOCodigoBarras,
        'tipo': tipo.toJson(),
        if (urlImagen != null) 'urlImagen': urlImagen,
      };

  /// Etiqueta combinada "Marca Modelo" para mostrar en Cards.
  String get descripcion => '$marca $modelo';

  Dispositivo copyWith({
    String? id,
    String? marca,
    String? modelo,
    String? imeiOCodigoBarras,
    TipoDispositivo? tipo,
    String? urlImagen,
  }) {
    return Dispositivo(
      id: id ?? this.id,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      imeiOCodigoBarras: imeiOCodigoBarras ?? this.imeiOCodigoBarras,
      tipo: tipo ?? this.tipo,
      urlImagen: urlImagen ?? this.urlImagen,
    );
  }

  @override
  String toString() =>
      'Dispositivo($descripcion, imei: $imeiOCodigoBarras, tipo: $tipo)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Dispositivo &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          imeiOCodigoBarras == other.imeiOCodigoBarras &&
          marca == other.marca &&
          modelo == other.modelo;

  @override
  int get hashCode =>
      id.hashCode ^
      marca.hashCode ^
      modelo.hashCode ^
      imeiOCodigoBarras.hashCode;
}

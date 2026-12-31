/// Datos de contacto del cliente que entrega el equipo.
///
/// Inmutable: cualquier modificación debe pasar por `copyWith`.
class Cliente {
  final String? id;
  final String nombreCompleto;
  final String telefono;
  final String email;

  const Cliente({
    this.id,
    required this.nombreCompleto,
    required this.telefono,
    required this.email,
  });

  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['id']?.toString(),
      nombreCompleto: json['nombreCompleto'] as String? ?? '',
      telefono: json['telefono'] as String? ?? '',
      email: json['email'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'nombreCompleto': nombreCompleto,
        'telefono': telefono,
        'email': email,
      };

  Cliente copyWith({
    String? id,
    String? nombreCompleto,
    String? telefono,
    String? email,
  }) {
    return Cliente(
      id: id ?? this.id,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
    );
  }

  @override
  String toString() =>
      'Cliente(id: $id, nombre: $nombreCompleto, tel: $telefono, email: $email)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Cliente &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nombreCompleto == other.nombreCompleto &&
          telefono == other.telefono &&
          email == other.email;

  @override
  int get hashCode =>
      id.hashCode ^ nombreCompleto.hashCode ^ telefono.hashCode ^ email.hashCode;
}

/// Candidato a modelo de dispositivo obtenido por OCR, Google Lens o una
/// búsqueda web probable.
library;

/// Normaliza un texto para comparaciones: minúsculas, sin acentos y con
/// separadores convertidos en espacios simples.
String normalizarComparacion(String texto) {
  const conAcento = 'áàäâéèëêíìïîóòöôúùüûñç';
  const sinAcento = 'aaaaeeeeiiiioooouuuunc';
  final buffer = StringBuffer();
  for (final rune in texto.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final idx = conAcento.indexOf(ch);
    buffer.write(idx >= 0 ? sinAcento[idx] : ch);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

/// Similitud entre dos textos basada en tokens (coeficiente de Dice).
/// Devuelve un valor entre 0 y 1.
double similitudTextos(String a, String b) {
  final tokensA = normalizarComparacion(a)
      .split(' ')
      .where((t) => t.isNotEmpty)
      .toSet();
  final tokensB = normalizarComparacion(b)
      .split(' ')
      .where((t) => t.isNotEmpty)
      .toSet();
  if (tokensA.isEmpty || tokensB.isEmpty) return 0;
  var comunes = 0;
  for (final t in tokensA) {
    if (tokensB.contains(t)) comunes++;
  }
  return (2 * comunes) / (tokensA.length + tokensB.length);
}

/// Un modelo candidato (marca + modelo) con su nivel de confianza y origen.
class CandidatoModelo {
  final String marca;
  final String modelo;

  /// Confianza heurística entre 0 y 1.
  final double confianza;

  /// Origen: "OCR", "Búsqueda web", "Google Suggest", "Google Lens"...
  final String fuente;

  /// Texto de apoyo (título del resultado, sugerencia, etc.).
  final String? detalle;

  const CandidatoModelo({
    required this.marca,
    required this.modelo,
    required this.confianza,
    required this.fuente,
    this.detalle,
  });

  String get nombreCompleto => '$marca $modelo'.trim();

  /// Clave normalizada para deduplicar candidatos.
  String get clave =>
      '${normalizarComparacion(marca)}|${normalizarComparacion(modelo)}';

  int get porcentajeCoincidencia => (confianza.clamp(0.0, 1.0) * 100).round();

  CandidatoModelo copyWith({
    String? marca,
    String? modelo,
    double? confianza,
    String? fuente,
    String? detalle,
  }) {
    return CandidatoModelo(
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      confianza: confianza ?? this.confianza,
      fuente: fuente ?? this.fuente,
      detalle: detalle ?? this.detalle,
    );
  }

  @override
  String toString() =>
      'CandidatoModelo($nombreCompleto, $porcentajeCoincidencia %, $fuente)';
}

/// Utilidades puras (sin red ni Flutter) para interpretar los resultados de
/// una búsqueda web tipo Google Lens / Google / DuckDuckGo y convertirlos en
/// candidatos de marca y modelo.
library;

import 'dart:convert';

import 'analizador_texto_dispositivo.dart';
import 'modelo_probable.dart';

/// Un resultado de búsqueda web ya limpio de HTML.
class ResultadoBusquedaWeb {
  final String titulo;
  final String resumen;

  const ResultadoBusquedaWeb({required this.titulo, this.resumen = ''});
}

/// Resultado de buscar el modelo probable de un equipo.
class ResultadoBusquedaModelo {
  final List<CandidatoModelo> candidatos;
  final List<String> consultas;
  final bool huboErrorRed;

  const ResultadoBusquedaModelo({
    this.candidatos = const [],
    this.consultas = const [],
    this.huboErrorRed = false,
  });

  bool get hayCandidatos => candidatos.isNotEmpty;
}

// ---------------------------------------------------------------------------
// Extracción de códigos técnicos
// ---------------------------------------------------------------------------

final _reCodigoSamsung = RegExp(
  r'\bSM-[A-Z]\d{3,4}[A-Z0-9]*(?:/(?:DS|N|E|B))?\b',
  caseSensitive: false,
);
final _reCodigoImpresora = RegExp(
  r'\b(?:DCP|MFC|HL|MF|LBP|ADS)[-\s]?[A-Z]?\d{3,4}[A-Za-z]*\b',
  caseSensitive: false,
);
final _reCodigoAudio = RegExp(
  r'\b(?:SRS|WH|WF|WI)[-\s]?[A-Z0-9]{3,7}\b',
  caseSensitive: false,
);

/// Extrae códigos técnicos (p. ej. `SM-A528B/DS`, `DCP-L2550DW`, `WH-1000XM5`)
/// presentes en un texto, en orden de aparición y sin duplicados.
List<String> extraerCodigosModelo(String texto) {
  if (texto.trim().isEmpty) return const [];
  final encontrados = <({int pos, String codigo})>[];
  for (final re in [_reCodigoSamsung, _reCodigoImpresora, _reCodigoAudio]) {
    for (final m in re.allMatches(texto)) {
      final codigo = m
          .group(0)!
          .toUpperCase()
          .replaceAll(RegExp(r'\s+'), '-');
      encontrados.add((pos: m.start, codigo: codigo));
    }
  }
  encontrados.sort((a, b) => a.pos.compareTo(b.pos));

  final vistos = <String>[];
  final salida = <String>[];
  for (final e in encontrados) {
    final norm = normalizarComparacion(e.codigo);
    if (norm.isEmpty) continue;
    if (vistos.any((v) => norm.contains(v) || v.contains(norm))) continue;
    vistos.add(norm);
    salida.add(e.codigo);
  }
  return salida;
}

// ---------------------------------------------------------------------------
// Construcción de consultas
// ---------------------------------------------------------------------------

bool _tieneSeparadorDeCodigo(String s) => s.contains('-') || s.contains('/');

/// Construye las consultas de búsqueda más útiles a partir de lo leído por OCR.
///
/// Prioriza códigos técnicos (`SM-A528B`), luego el nombre comercial detectado
/// (`Samsung Galaxy A52s 5G`) y, si solo hay marca, busca una línea con
/// indicios de modelo (`Galaxy A5`).
List<String> construirConsultasBusqueda({
  required String textoOcr,
  String? marca,
  String? modelo,
}) {
  final consultas = <String>[];

  void agregar(String valor) {
    final limpia = valor.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (limpia.isEmpty) return;
    final norm = normalizarComparacion(limpia);
    if (norm.isEmpty) return;
    if (consultas.any((c) => normalizarComparacion(c) == norm)) return;
    consultas.add(limpia);
  }

  final marcaLimpia = (marca ?? '').trim();
  final modeloLimpio = (modelo ?? '').trim();
  final codigos = extraerCodigosModelo(textoOcr);

  for (final codigo in codigos.take(2)) {
    final base = codigo.split('/').first;
    if (_tieneSeparadorDeCodigo(base)) {
      // "SM-A528B", "DCP-L2550DW": el código solo suele ser suficiente.
      agregar(base);
    } else {
      agregar([marcaLimpia, base].where((e) => e.isNotEmpty).join(' '));
    }
  }

  if (modeloLimpio.isNotEmpty) {
    final modeloNorm = normalizarComparacion(modeloLimpio);
    final baseModelo = modeloNorm.split(' ').first;
    final yaCubierto = codigos.any((c) {
      final codNorm = normalizarComparacion(c);
      final baseCod = codNorm.split(' ').first;
      return modeloNorm.startsWith(codNorm) ||
          codNorm.startsWith(modeloNorm) ||
          (baseModelo.contains('-') && baseModelo == baseCod);
    });
    if (!yaCubierto) {
      agregar([marcaLimpia, modeloLimpio].where((e) => e.isNotEmpty).join(' '));
    }
  } else if (marcaLimpia.isNotEmpty) {
    final pista = _pistaDeModelo(textoOcr, marcaLimpia);
    if (pista != null) agregar('$marcaLimpia $pista');
  }

  return consultas.take(3).toList();
}

const _palabrasClaveModelo = <String>[
  'galaxy',
  'iphone',
  'ipad',
  'macbook',
  'redmi',
  'poco',
  'moto',
  'xperia',
  'pixel',
  'oneplus',
  'reno',
  'matebook',
  'thinkpad',
  'thinkbook',
  'ideapad',
  'yoga',
  'legion',
  'inspiron',
  'latitude',
  'xps',
  'pavilion',
  'elitebook',
  'probook',
  'laserjet',
  'deskjet',
  'officejet',
  'ecotank',
  'workforce',
  'pixma',
  'maxify',
  'imageclass',
  'soundlink',
  'soundcore',
  'flip',
  'charge',
  'partybox',
  'xboom',
  'ecosys',
  'taskalfa',
  'workcentre',
];

String? _pistaDeModelo(String texto, String marca) {
  final tokensMarca = normalizarComparacion(marca).split(' ');
  for (final linea in texto.split('\n')) {
    final norm = normalizarComparacion(linea);
    if (!_palabrasClaveModelo.any((p) => norm.contains(p))) continue;

    final tokens = <String>[];
    for (final t in norm.split(' ')) {
      if (t.isEmpty) continue;
      if (_palabrasIntencion.contains(t)) break;
      if (tokensMarca.contains(t) || _palabrasRuido.contains(t)) continue;
      tokens.add(t);
      if (tokens.length >= 5) break;
    }
    if (tokens.isEmpty) continue;
    if (!tokens.any((t) => RegExp(r'\d').hasMatch(t))) continue;
    return tokens.join(' ');
  }
  return null;
}

// ---------------------------------------------------------------------------
// Limpieza de texto y formato visible
// ---------------------------------------------------------------------------

const _palabrasIntencion = <String>{
  'precio',
  'precios',
  'caracteristicas',
  'especificaciones',
  'especificacion',
  'opiniones',
  'opinion',
  'review',
  'reviews',
  'analisis',
  'comparativa',
  'comparacion',
  'diferencias',
  'diferencia',
  'vs',
  'versus',
  'driver',
  'drivers',
  'firmware',
  'manual',
  'manuales',
  'guia',
  'tutorial',
  'specs',
  'ficha',
  'tecnica',
  'tecnico',
  'actualizar',
  'actualizacion',
  'update',
  'updates',
  'comprar',
  'venta',
  'vender',
  'donde',
  'como',
  'que',
  'cual',
  'mejor',
  'mejores',
  'troubleshooting',
  'error',
  'falla',
  'fallas',
  'reparar',
  'reparacion',
  'desbloquear',
  'liberar',
  'reset',
  'frp',
  'garantia',
  'envio',
  'gratis',
  'oferta',
  'barato',
  'barata',
  'bolivia',
  'mexico',
  'peru',
  'argentina',
  'colombia',
  'chile',
  'ecuador',
  'espana',
  'usa',
  'venezuela',
  'paraguay',
  'uruguay',
  'brasil',
  'guatemala',
  'honduras',
  'panama',
  'republica',
  'dominicana',
  'salvador',
  'nicaragua',
  'cuba',
};

const _palabrasRuido = <String>{
  ..._palabrasIntencion,
  'modelo',
  'model',
  'marca',
  'brand',
  'celular',
  'celulares',
  'telefono',
  'telefonos',
  'smartphone',
  'movil',
  'laptop',
  'notebook',
  'computadora',
  'computador',
  'impresora',
  'printer',
  'multifuncional',
  'parlante',
  'speaker',
  'bocina',
  'portatil',
  'inalambrico',
  'inalambrica',
  'bluetooth',
  'wifi',
  'android',
  'ios',
  'windows',
  'macos',
  'linux',
  'color',
  'colores',
  'negro',
  'negra',
  'blanco',
  'blanca',
  'azul',
  'plata',
  'plateado',
  'plateada',
  'gris',
  'dorado',
  'dorada',
  'verde',
  'rosa',
  'morado',
  'morada',
  'rojo',
  'roja',
  'amarillo',
  'titanio',
  'titanium',
  'grafito',
  'graphite',
  'midnight',
  'starlight',
  'lavender',
  'lavanda',
  'menta',
  'mint',
  'crema',
  'cream',
  'beige',
  'bronce',
  'bronze',
  'original',
  'originales',
  'usado',
  'usada',
  'segunda',
  'mano',
  'nuevo',
  'nueva',
  'seminuevo',
  'hard',
  'el',
  'la',
  'los',
  'las',
  'un',
  'una',
  'unos',
  'unas',
  'de',
  'del',
  'al',
  'a',
  'en',
  'con',
  'sin',
  'por',
  'para',
  'es',
  'son',
  'se',
  'su',
  'sus',
  'y',
  'o',
  'u',
  'e',
  'lo',
  'le',
  'les',
  'mi',
  'mis',
  'tu',
  'tus',
  'este',
  'esta',
  'esto',
  'estos',
  'estas',
  'mas',
  'menos',
  'muy',
  'ya',
  'si',
  'no',
  'ni',
  'pero',
  'sino',
  'entre',
  'sobre',
  'hasta',
  'desde',
  'segun',
  'durante',
  'mediante',
};

const _casingEspecial = <String, String>{
  'galaxy': 'Galaxy',
  'iphone': 'iPhone',
  'ipad': 'iPad',
  'macbook': 'MacBook',
  'airpods': 'AirPods',
  'redmi': 'Redmi',
  'poco': 'POCO',
  'xiaomi': 'Xiaomi',
  'moto': 'Moto',
  'xperia': 'Xperia',
  'oneplus': 'OnePlus',
  'realme': 'realme',
  'thinkpad': 'ThinkPad',
  'thinkbook': 'ThinkBook',
  'ideapad': 'IdeaPad',
  'thinkcentre': 'ThinkCentre',
  'ideacentre': 'IdeaCentre',
  'yoga': 'Yoga',
  'legion': 'Legion',
  'laserjet': 'LaserJet',
  'deskjet': 'DeskJet',
  'officejet': 'OfficeJet',
  'pagewide': 'PageWide',
  'designjet': 'DesignJet',
  'ecotank': 'EcoTank',
  'workforce': 'WorkForce',
  'surecolor': 'SureColor',
  'pixma': 'PIXMA',
  'maxify': 'MAXIFY',
  'imageclass': 'imageCLASS',
  'imagerunner': 'imageRUNNER',
  'selphy': 'SELPHY',
  'workcentre': 'WorkCentre',
  'versalink': 'VersaLink',
  'altalink': 'AltaLink',
  'ecosys': 'ECOSYS',
  'taskalfa': 'TASKalfa',
  'soundlink': 'SoundLink',
  'soundcore': 'Soundcore',
  'soundtouch': 'SoundTouch',
  'xboom': 'XBOOM',
  'partybox': 'PartyBox',
  'elitebook': 'EliteBook',
  'probook': 'ProBook',
  'spectre': 'Spectre',
  'pavilion': 'Pavilion',
  'omen': 'OMEN',
  'prodesk': 'ProDesk',
  'elitedesk': 'EliteDesk',
  'optiplex': 'OptiPlex',
  'inspiron': 'Inspiron',
  'latitude': 'Latitude',
  'vostro': 'Vostro',
  'xps': 'XPS',
  'alienware': 'Alienware',
  'zenbook': 'ZenBook',
  'vivobook': 'VivoBook',
  'rog': 'ROG',
  'strix': 'Strix',
  'zephyrus': 'Zephyrus',
  'aspire': 'Aspire',
  'nitro': 'Nitro',
  'predator': 'Predator',
  'satellite': 'Satellite',
  'dynabook': 'Dynabook',
  'surface': 'Surface',
  'pro': 'Pro',
  'max': 'Max',
  'plus': 'Plus',
  'ultra': 'Ultra',
  'lite': 'Lite',
  'mini': 'Mini',
  'fold': 'Fold',
  'flip': 'Flip',
  'note': 'Note',
  'tab': 'Tab',
  'gen': 'Gen',
  'neo': 'Neo',
  'duo': 'Duo',
  'prime': 'Prime',
  'active': 'Active',
  'series': 'Series',
  'smart': 'Smart',
  'tank': 'Tank',
  'fe': 'FE',
  'se': 'SE',
  'xl': 'XL',
  '5g': '5G',
  '4g': '4G',
  'lte': 'LTE',
  'oled': 'OLED',
  'mfp': 'MFP',
  'rgb': 'RGB',
};

/// Da formato legible a un nombre de modelo en minúsculas o mayúsculas
/// (p. ej. `galaxy a52s 5g` → `Galaxy A52s 5G`). Respeta el texto que ya
/// viene con mayúsculas y minúsculas combinadas.
String formatearNombreVisible(String texto) {
  final palabras = texto.trim().split(RegExp(r'\s+'));
  final salida = <String>[];
  for (final p in palabras) {
    if (p.isEmpty) continue;
    final tieneMin = RegExp(r'[a-záéíóúüñ]').hasMatch(p);
    final tieneMay = RegExp(r'[A-ZÁÉÍÓÚÜÑ]').hasMatch(p);
    final todoMayus = tieneMay && !tieneMin;
    final todoMinus = tieneMin && !tieneMay;

    // Ya tiene mayúsculas y minúsculas mezcladas: se respeta (Galaxy, A52s...).
    if (!todoMayus && !todoMinus) {
      salida.add(p);
      continue;
    }

    // Códigos con guion/barra y dígitos: todo en mayúsculas (DCP-L2550DW).
    if (RegExp(r'[-/+]').hasMatch(p) &&
        RegExp(r'\d').hasMatch(p) &&
        RegExp(r'[A-Za-z]').hasMatch(p)) {
      salida.add(p.toUpperCase());
      continue;
    }

    final lower = p.toLowerCase();
    final especial = _casingEspecial[lower];
    if (especial != null) {
      salida.add(especial);
      continue;
    }

    if (RegExp(r'^\d').hasMatch(p)) {
      // "5g" → "5G", "13t" → "13T", "128gb" → "128GB".
      salida.add(p.replaceAllMapped(
        RegExp(r'^(\d+)([A-Za-z]+)$'),
        (m) => '${m[1]}${m[2]!.toUpperCase()}',
      ));
      continue;
    }

    // Mayúscula inicial y resto en minúsculas ("a52s" → "A52s").
    salida.add(lower[0].toUpperCase() + lower.substring(1));
  }
  return salida.join(' ');
}

String _decodificarHtml(String fragmento) {
  var s = fragmento.replaceAll(RegExp(r'<[^>]+>'), ' ');
  const entidades = <String, String>{
    '&nbsp;': ' ',
    '&amp;': '&',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&aacute;': 'á',
    '&eacute;': 'é',
    '&iacute;': 'í',
    '&oacute;': 'ó',
    '&uacute;': 'ú',
    '&ntilde;': 'ñ',
    '&uuml;': 'ü',
    '&Aacute;': 'Á',
    '&Eacute;': 'É',
    '&Iacute;': 'Í',
    '&Oacute;': 'Ó',
    '&Uacute;': 'Ú',
    '&Ntilde;': 'Ñ',
    '&hellip;': '…',
    '&ndash;': '–',
    '&mdash;': '—',
    '&deg;': '°',
    '&ordm;': 'º',
    '&ordf;': 'ª',
  };
  entidades.forEach((clave, valor) => s = s.replaceAll(clave, valor));
  s = s.replaceAllMapped(
    RegExp(r'&#x([0-9a-fA-F]+);'),
    (m) => String.fromCharCode(int.tryParse(m[1]!, radix: 16) ?? 32),
  );
  s = s.replaceAllMapped(
    RegExp(r'&#(\d+);'),
    (m) => String.fromCharCode(int.tryParse(m[1]!) ?? 32),
  );
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

// ---------------------------------------------------------------------------
// Parsers de resultados de buscadores
// ---------------------------------------------------------------------------

/// Extrae títulos y resúmenes del HTML de DuckDuckGo (versión sin JS).
List<ResultadoBusquedaWeb> extraerResultadosDuckDuckGo(String html) {
  final titulos = RegExp(
    r'<a[^>]*class="[^"]*result__a[^"]*"[^>]*>(.*?)</a>',
    dotAll: true,
  )
      .allMatches(html)
      .map((m) => _decodificarHtml(m.group(1) ?? ''))
      .where((t) => t.isNotEmpty)
      .toList();
  final resumenes = RegExp(
    r'<a[^>]*class="[^"]*result__snippet[^"]*"[^>]*>(.*?)</a>',
    dotAll: true,
  )
      .allMatches(html)
      .map((m) => _decodificarHtml(m.group(1) ?? ''))
      .toList();

  final resultados = <ResultadoBusquedaWeb>[];
  for (var i = 0; i < titulos.length; i++) {
    resultados.add(ResultadoBusquedaWeb(
      titulo: titulos[i],
      resumen: i < resumenes.length ? resumenes[i] : '',
    ));
  }
  return resultados;
}

/// Extrae títulos y resúmenes del HTML de Bing.
List<ResultadoBusquedaWeb> extraerResultadosBing(String html) {
  final resultados = <ResultadoBusquedaWeb>[];
  final bloques = RegExp(
    r'<li[^>]*class="[^"]*b_algo[^"]*"[^>]*>(.*?)</li>',
    dotAll: true,
  ).allMatches(html);
  for (final b in bloques) {
    final bloque = b.group(1) ?? '';
    final mTitulo =
        RegExp(r'<h2[^>]*>(.*?)</h2>', dotAll: true).firstMatch(bloque);
    if (mTitulo == null) continue;
    final titulo = _decodificarHtml(mTitulo.group(1) ?? '');
    if (titulo.isEmpty) continue;
    final mResumen =
        RegExp(r'<p[^>]*>(.*?)</p>', dotAll: true).firstMatch(bloque);
    resultados.add(ResultadoBusquedaWeb(
      titulo: titulo,
      resumen:
          mResumen != null ? _decodificarHtml(mResumen.group(1) ?? '') : '',
    ));
  }
  return resultados;
}

/// Extrae la lista de sugerencias del JSON de Google Suggest.
List<String> extraerSugerenciasGoogle(String cuerpo) {
  try {
    final data = jsonDecode(cuerpo);
    if (data is List && data.length > 1 && data[1] is List) {
      return (data[1] as List)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
  } catch (_) {
    // Respuesta inesperada: se ignora.
  }
  return const [];
}

// ---------------------------------------------------------------------------
// Candidatos a partir de resultados / sugerencias / texto libre
// ---------------------------------------------------------------------------

/// Limpia una sugerencia de autocompletado: quita intenciones de búsqueda
/// ("precio", "características", "driver"...) y geografía, conservando los
/// guiones de códigos como `SM-A528B/DS` o `DCP-L2550DW`.
String limpiarConsultaSugerencia(String sugerencia) {
  final palabras = sugerencia.trim().split(RegExp(r'\s+'));
  final salida = <String>[];
  final normSalida = <String>[];
  for (final palabra in palabras) {
    // Conserva letras, números y los separadores útiles de códigos.
    final token = palabra
        .replaceAll(
          RegExp(r'[^\wáéíóúüñÁÉÍÓÚÜÑ+\-/.]', unicode: true),
          '',
        )
        .replaceAll(RegExp(r'^[.\-/]+|[.\-/]+$'), '');
    if (token.isEmpty) continue;
    final norm = normalizarComparacion(token);
    if (norm.isEmpty) continue;

    final partes = norm.split(' ');
    if (partes.any(_palabrasIntencion.contains)) break;
    if (partes.every(_palabrasRuido.contains)) continue;
    // No repetir conectividad ("4g y 5g" → solo "4g").
    if (partes.every((t) => t == '4g' || t == '5g') &&
        normSalida.any((t) => t == '4g' || t == '5g')) {
      continue;
    }
    salida.add(token);
    normSalida.addAll(partes);
    if (salida.length >= 8) break;
  }
  return salida.join(' ');
}

List<CandidatoModelo> extraerCandidatosDeResultados(
  List<ResultadoBusquedaWeb> resultados, {
  String? marcaEsperada,
  String modeloEsperado = '',
  String textoReferencia = '',
  String fuente = 'Búsqueda web',
  List<String> consultas = const [],
}) {
  final lineas = <_LineaPeso>[];
  for (final r in resultados) {
    if (r.titulo.trim().isNotEmpty) {
      lineas.add(_LineaPeso(r.titulo, 1.0, r.titulo));
    }
    if (r.resumen.trim().isNotEmpty) {
      lineas.add(_LineaPeso(r.resumen, 0.5, r.titulo));
    }
  }
  return _extraerCandidatosDeLineas(
    lineas,
    marcaEsperada: marcaEsperada,
    modeloEsperado: modeloEsperado,
    textoReferencia: textoReferencia,
    fuente: fuente,
    consultas: consultas,
  );
}

List<CandidatoModelo> extraerCandidatosDeSugerencias(
  List<String> sugerencias, {
  String? marcaEsperada,
  String modeloEsperado = '',
  String textoReferencia = '',
  String fuente = 'Google Suggest',
  List<String> consultas = const [],
}) {
  final lineas = <_LineaPeso>[];
  for (final s in sugerencias) {
    final limpia = limpiarConsultaSugerencia(s);
    if (limpia.isEmpty) continue;
    lineas.add(_LineaPeso(limpia, 1.0, s));
  }
  return _extraerCandidatosDeLineas(
    lineas,
    marcaEsperada: marcaEsperada,
    modeloEsperado: modeloEsperado,
    textoReferencia: textoReferencia,
    fuente: fuente,
    consultas: consultas,
  );
}

/// Extrae candidatos de un texto libre, por ejemplo el texto visible de la
/// página de resultados de Google Lens.
List<CandidatoModelo> extraerCandidatosDeTexto(
  String texto, {
  String? marcaEsperada,
  String modeloEsperado = '',
  String textoReferencia = '',
  String fuente = 'Google Lens',
  List<String> consultas = const [],
  int maxLineas = 180,
}) {
  final lineas = <_LineaPeso>[];
  var i = 0;
  for (final raw in texto.split('\n')) {
    final l = raw.trim();
    if (l.isEmpty) continue;
    i++;
    if (i > maxLineas) break;
    if (l.length > 160) continue; // párrafos largos: poco probables como título
    lineas.add(_LineaPeso(l, i <= 60 ? 1.0 : 0.5, null));
  }
  return _extraerCandidatosDeLineas(
    lineas,
    marcaEsperada: marcaEsperada,
    modeloEsperado: modeloEsperado,
    textoReferencia: textoReferencia,
    fuente: fuente,
    consultas: consultas,
  );
}

/// Combina candidatos de varias fuentes, suma confianza si coinciden y ordena.
List<CandidatoModelo> fusionarCandidatos(
  Iterable<CandidatoModelo> candidatos,
) {
  final porClave = <String, CandidatoModelo>{};
  final fuentesPorClave = <String, Set<String>>{};
  for (final c in candidatos) {
    final clave = c.clave;
    final fuentes = c.fuente
        .split(' + ')
        .map((f) => f.trim())
        .where((f) => f.isNotEmpty);
    fuentesPorClave.putIfAbsent(clave, () => <String>{}).addAll(fuentes);

    final previo = porClave[clave];
    if (previo == null) {
      porClave[clave] = c;
    } else {
      porClave[clave] = previo.copyWith(
        confianza:
            c.confianza > previo.confianza ? c.confianza : previo.confianza,
        detalle: previo.detalle ?? c.detalle,
      );
    }
  }

  final resultado = <CandidatoModelo>[];
  porClave.forEach((clave, c) {
    final fuentes = fuentesPorClave[clave]!;
    final bono = fuentes.length > 1 ? 0.06 : 0.0;
    resultado.add(c.copyWith(
      confianza: (c.confianza + bono).clamp(0.05, 0.99),
      fuente: fuentes.join(' + '),
    ));
  });
  resultado.sort((a, b) {
    final porConfianza = b.confianza.compareTo(a.confianza);
    if (porConfianza != 0) return porConfianza;
    final tokensA = normalizarComparacion(a.modelo).split(' ').length;
    final tokensB = normalizarComparacion(b.modelo).split(' ').length;
    final porEspecificidad = tokensB.compareTo(tokensA);
    if (porEspecificidad != 0) return porEspecificidad;
    return a.nombreCompleto.compareTo(b.nombreCompleto);
  });
  return resultado;
}

class _LineaPeso {
  final String texto;
  final double peso;
  final String? detalle;

  const _LineaPeso(this.texto, this.peso, this.detalle);
}

class _CuentaCandidato {
  final CandidatoModelo candidato;
  double peso = 0;
  int apariciones = 0;
  final List<String> detalles = [];

  _CuentaCandidato(this.candidato);
}

List<CandidatoModelo> _extraerCandidatosDeLineas(
  List<_LineaPeso> lineas, {
  required String? marcaEsperada,
  required String modeloEsperado,
  required String textoReferencia,
  required String fuente,
  required List<String> consultas,
}) {
  if (lineas.isEmpty) return const [];
  const analizador = AnalizadorTextoDispositivo();
  final cuentas = <String, _CuentaCandidato>{};

  for (final linea in lineas) {
    final datos = analizador.analizar(linea.texto);
    final marca = datos.marca;
    final modeloBruto = datos.modelo;
    if (marca == null || modeloBruto == null) continue;

    final modelo = formatearNombreVisible(modeloBruto);
    if (_esModeloRuido(modelo, marca)) continue;

    final candidato = CandidatoModelo(
      marca: marca,
      modelo: modelo,
      confianza: 0,
      fuente: fuente,
      detalle: linea.detalle,
    );
    final cuenta =
        cuentas.putIfAbsent(candidato.clave, () => _CuentaCandidato(candidato));
    cuenta.peso += linea.peso;
    cuenta.apariciones++;
    if (linea.detalle != null &&
        linea.detalle!.trim().isNotEmpty &&
        cuenta.detalles.length < 5) {
      cuenta.detalles.add(linea.detalle!);
    }
  }

  if (cuentas.isEmpty) return const [];

  var maxPeso = 0.0;
  for (final c in cuentas.values) {
    if (c.peso > maxPeso) maxPeso = c.peso;
  }

  final marcaEspNorm =
      marcaEsperada == null ? null : normalizarComparacion(marcaEsperada);
  final consultasNorm = consultas
      .map(normalizarComparacion)
      .where((c) => c.length >= 3)
      .toList();
  final referencia = '$modeloEsperado $textoReferencia'.trim();

  final resultado = <CandidatoModelo>[];
  for (final cuenta in cuentas.values) {
    final cand = cuenta.candidato;
    final frecuencia = maxPeso > 0 ? cuenta.peso / maxPeso : 0.0;
    final coincideMarca = marcaEspNorm == null
        ? 0.0
        : (normalizarComparacion(cand.marca) == marcaEspNorm ? 1.0 : 0.0);
    final similitud = similitudTextos(cand.nombreCompleto, referencia);
    final detalleNorm = normalizarComparacion(cuenta.detalles.join(' '));
    final contieneConsulta =
        consultasNorm.any((q) => detalleNorm.contains(q));
    final repetido = cuenta.apariciones > 1;

    final confianza = 0.42 * frecuencia +
        0.20 * coincideMarca +
        0.20 * similitud +
        0.10 * (contieneConsulta ? 1 : 0) +
        0.08 * (repetido ? 1 : 0);

    resultado.add(cand.copyWith(
      confianza: confianza.clamp(0.05, 0.99),
      detalle: cuenta.detalles.isNotEmpty ? cuenta.detalles.first : null,
    ));
  }

  resultado.sort((a, b) {
    final porConfianza = b.confianza.compareTo(a.confianza);
    if (porConfianza != 0) return porConfianza;
    final pesoA = cuentas[a.clave]?.peso ?? 0;
    final pesoB = cuentas[b.clave]?.peso ?? 0;
    final porPeso = pesoB.compareTo(pesoA);
    if (porPeso != 0) return porPeso;
    // A igualdad de confianza, el modelo más específico primero.
    final tokensA = normalizarComparacion(a.modelo).split(' ').length;
    final tokensB = normalizarComparacion(b.modelo).split(' ').length;
    final porEspecificidad = tokensB.compareTo(tokensA);
    if (porEspecificidad != 0) return porEspecificidad;
    return a.nombreCompleto.compareTo(b.nombreCompleto);
  });
  return resultado;
}

bool _esModeloRuido(String modelo, String marca) {
  final norm = normalizarComparacion(modelo);
  if (norm.isEmpty) return true;
  if (norm == normalizarComparacion(marca)) return true;
  // Los códigos internos de Samsung (SM-A528B/DS...) sirven para buscar, pero
  // no se proponen como nombre comercial: la búsqueda ya los resuelve.
  if (RegExp(r'^sm [a-z]\d{3}').hasMatch(norm)) return true;
  final tokens = norm.split(' ');
  if (tokens.length > 6) return true;
  if (tokens.any(_palabrasRuido.contains)) return true;
  // "Galaxy A52 4G y 5G": conectores sueltos indican título de noticia/comparación.
  if (tokens.length > 2 && tokens.contains('y')) return true;
  final tieneDigito = tokens.any((t) => RegExp(r'\d').hasMatch(t));
  // Un modelo de una sola palabra sin números ("Surface", "ThinkPad") es
  // demasiado genérico para proponerlo como modelo probable.
  if (!tieneDigito && tokens.length < 2) return true;
  return false;
}

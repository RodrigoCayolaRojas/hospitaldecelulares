/// Analiza el texto obtenido por OCR (cámara) de un equipo, su caja o etiqueta
/// para intentar detectar automáticamente la marca y el modelo.
///
/// No depende de Flutter ni de plugins: es Dart puro y fácil de testear.
library;

/// Datos detectados en el texto reconocido.
class DatosDetectadosDispositivo {
  final String? marca;
  final String? modelo;

  const DatosDetectadosDispositivo({this.marca, this.modelo});

  bool get hayDeteccion => marca != null || modelo != null;

  @override
  String toString() =>
      'DatosDetectadosDispositivo(marca: $marca, modelo: $modelo)';
}

class _DefinicionMarca {
  final String nombre;

  /// Nombres propios de la marca (peso alto).
  final List<String> aliasMarca;

  /// Líneas de producto que implican la marca (peso medio).
  final List<String> aliasFamilia;

  const _DefinicionMarca(this.nombre, this.aliasMarca,
      [this.aliasFamilia = const []]);
}

const _marcas = <_DefinicionMarca>[
  _DefinicionMarca(
      'Apple', ['apple'], ['iphone', 'ipad', 'macbook', 'imac', 'airpods']),
  _DefinicionMarca('Samsung', ['samsung'], ['galaxy']),
  _DefinicionMarca(
      'Xiaomi', ['xiaomi'], ['redmi', 'poco', 'redmibook', 'pocophone']),
  _DefinicionMarca('Motorola', ['motorola', 'moto'], []),
  _DefinicionMarca('Huawei', ['huawei'], ['matebook']),
  _DefinicionMarca('Honor', ['honor'], []),
  _DefinicionMarca('Oppo', ['oppo'], ['reno']),
  _DefinicionMarca('Vivo', ['vivo'], []),
  _DefinicionMarca('Realme', ['realme'], []),
  _DefinicionMarca('OnePlus', ['oneplus', 'one plus'], []),
  _DefinicionMarca('Google', ['google'], ['pixel']),
  _DefinicionMarca('Sony', ['sony'], ['xperia']),
  _DefinicionMarca('Nokia', ['nokia'], []),
  _DefinicionMarca('LG', ['lg'], []),
  _DefinicionMarca('ZTE', ['zte'], []),
  _DefinicionMarca('TCL', ['tcl'], []),
  _DefinicionMarca('Tecno', ['tecno'], []),
  _DefinicionMarca('Infinix', ['infinix'], []),
  _DefinicionMarca('Dell', ['dell'],
      ['inspiron', 'vostro', 'latitude', 'xps', 'alienware', 'optiplex']),
  _DefinicionMarca(
      'HP',
      ['hp', 'hewlett packard', 'hewlett-packard'],
      [
        'pavilion',
        'elitebook',
        'probook',
        'spectre',
        'omen',
        'laserjet',
        'deskjet',
        'officejet',
        'prodesk',
        'elitedesk',
        'smart tank',
      ]),
  _DefinicionMarca(
      'Lenovo',
      ['lenovo'],
      [
        'thinkpad',
        'thinkbook',
        'ideapad',
        'yoga',
        'legion',
        'thinkcentre',
        'ideacentre',
      ]),
  _DefinicionMarca('Asus', ['asus'],
      ['zenbook', 'vivobook', 'rog strix', 'rog zephyrus', 'tuf gaming']),
  _DefinicionMarca('Acer', ['acer'], ['aspire', 'nitro', 'predator']),
  _DefinicionMarca('MSI', ['msi'], []),
  _DefinicionMarca('Toshiba', ['toshiba', 'dynabook'], []),
  _DefinicionMarca('Microsoft', ['microsoft'], ['surface']),
  _DefinicionMarca('Compaq', ['compaq'], []),
  _DefinicionMarca('Gigabyte', ['gigabyte'], ['aorus']),
  _DefinicionMarca('JBL', ['jbl'], []),
  _DefinicionMarca('Bose', ['bose'], ['soundlink', 'soundtouch']),
  _DefinicionMarca('Anker', ['anker'], ['soundcore']),
  _DefinicionMarca('Marshall', ['marshall'], [
    'emberton',
    'stanmore',
    'acton',
    'woburn',
    'kilburn',
    'willen',
    'tufton',
    'stockwell',
    'middleton',
  ]),
  _DefinicionMarca('Harman Kardon', ['harman kardon', 'harman/kardon'], []),
  _DefinicionMarca('Logitech', ['logitech'], ['ultimate ears']),
  _DefinicionMarca(
      'Epson', ['epson'], ['ecotank', 'workforce', 'surecolor', 'picturemate']),
  _DefinicionMarca('Canon', ['canon'], [
    'pixma',
    'maxify',
    'imageclass',
    'imagerunner',
    'selphy',
    'i-sensys',
  ]),
  _DefinicionMarca('Brother', ['brother'], []),
  _DefinicionMarca(
      'Xerox', ['xerox'], ['workcentre', 'versalink', 'altalink', 'phaser']),
  _DefinicionMarca('Ricoh', ['ricoh'], []),
  _DefinicionMarca('Kyocera', ['kyocera'], ['ecosys', 'taskalfa']),
  _DefinicionMarca('Lexmark', ['lexmark'], []),
  _DefinicionMarca('Pantum', ['pantum'], []),
  _DefinicionMarca('OKI', ['oki'], []),
  _DefinicionMarca('Zebra', ['zebra'], []),
];

/// Patrones de nombres comerciales de modelo, en orden de prioridad.
/// El texto del modelo se toma desde el inicio de la coincidencia hasta el
/// final de la línea y luego se limpia con [_AnalizadorTextoDispositivo._limpiarModelo].
const _patronesModelo = <String>[
  // --- Apple ---
  r'\biPhone\s+SE(?:\s*\(\d{4}\))?',
  r'\biPhone\s+\d{1,2}(?:\s?(?:Pro\s?Max|Pro|Plus|mini|e|Air))?(?:\s*\(\d{4}\))?',
  r'\biPad(?:\s+(?:Pro|Air|mini))?(?:\s+\d{1,2}(?:\.\d)?(?:st|nd|rd|th)?(?:\s+Gen(?:eration)?)?)?',
  r'\bMacBook\s+(?:Air|Pro)(?:\s+(?:M\d(?:\s+(?:Pro|Max|Ultra))?|\d{2,4}))?',
  // --- Samsung ---
  r'\bGalaxy\s+(?:[ASMFJ]\d{2,3}[A-Za-z]*\+?|Note\s?\d{1,2}[A-Za-z]*|(?:Z\s?)?(?:Fold|Flip)\s?\d{1,2}|Tab\s?[SFA]\d{1,2}[A-Za-z]*\+?|Xcover\s?\d{1,2})(?:\s+(?:Ultra|Plus|Lite|FE|Fan\s+Edition|5G|4G))*',
  // --- Xiaomi ---
  r'\bRedmi\s+(?:Note\s+)?\d{1,2}[A-Za-z]?(?:\s+(?:Pro\s?\+?|Pro|Plus|Ultra|Lite|5G|4G|SE))*',
  r'\bPOCO\s+(?:[A-Z]\d{1,2}[A-Za-z]?|F\d{1,2}|X\d{1,2}|M\d{1,2})(?:\s+(?:Pro\s?\+?|Pro|5G|Lite|Plus))*',
  r'\bXiaomi\s+(?:Mi\s+)?(?:\d{1,2}[A-Za-z]?|Note\s+\d{1,2}[A-Za-z]?|Pad\s+\d{1,2})(?:\s+(?:Pro|Ultra|Lite|T|C|5G|Plus))*',
  r'\bMi\s+\d{1,2}[A-Za-z]?(?:\s+(?:Pro|Ultra|Lite|T|C|5G))*',
  // --- Motorola ---
  r'\bMoto\s+(?:[GECX]\d{0,2}[A-Za-z]*\+?|One\s+(?:Fusion|Hyper|Action|Macro|Zoom|5G)?)(?:\s+(?:Power|Play|Plus|Fusion|Stylus|5G|4G|Pro|Ultra|Neo|XT\d+))*',
  r'\b(?:Motorola\s+)?Edge\s+\d{1,2}(?:\s+(?:Pro|Ultra|Fusion|Neo|5G|40|50))*',
  // --- Huawei / Honor ---
  r'\b(?:Huawei\s+)?(?:P(?:20|30|40|50|60|70|80|90)|Mate\s?\d{1,2}|Nova\s?\d{1,2}[A-Za-z]?|Y\d[A-Za-z]?)(?:\s?(?:Pro|Lite|Plus|Smart|Pocket|SE|X\d?|RS|5G|4G))?',
  r'\bMateBook\s+[A-Z]?\d{1,2}(?:\s+(?:Pro|X|E|D|S))?',
  r'\bHonor\s+(?:Magic\s?\d(?:\s+(?:Pro|Ultimate|Lite))?|X\d{1,2}[A-Za-z]?(?:\s+(?:Pro|Max|5G))?|N\d{1,2}(?:\s+Pro)?|Play\s*\d?[A-Za-z]?|Pad\s+\d{1,2})',
  // --- Google / Sony / OnePlus / Nokia / Oppo / Vivo / Realme ---
  r'\bPixel\s+\d{1,2}[a-zA-Z]?(?:\s+(?:Pro\s?XL|Pro\s?Fold|Pro|XL|Fold|a|5G))*',
  r'\bSony\s+(?:WH|WF|WI|SRS|HT)[- ]?[A-Z0-9]{3,6}\b',
  r'\bXperia\s+[A-Z]?\d{1,2}[A-Za-z]*(?:\s+(?:II|III|IV|V|VI|VII|Pro|Plus|Ultra|Compact|5G))*',
  r'\bOnePlus\s+(?:Nord\s+)?\d{1,2}[A-Za-z]?(?:\s+(?:Pro|T|CE|Lite|N\d+|5G))*',
  r'\bNokia\s+\d{1,2}(?:\.\d{1,2})?(?:\s+(?:Plus|Lite|PureView))*',
  r'\bOPPO\s+[A-Z]\d{1,3}[A-Za-z]?(?:\s+(?:Pro|Plus|5G|Lite))*',
  r'\b(?:Reno|Find)\s+(?:X?\d{1,3}[A-Za-z]?|N\d(?: Flip)?)(?:\s+(?:Pro|Plus|Ultra|Flip|5G|Z|F))*',
  r'\bvivo\s+[VXY]\d{1,3}[A-Za-z]?(?:\s+(?:Pro|Plus|Lite|s|5G|e))*',
  r'\brealme\s+(?:C\d{2,3}|Narzo\s?\d{1,2}[A-Za-z]?|GT(?:\s+(?:Neo\s?\d|Master|\d{1,2}))?|\d{1,2}(?:\s+(?:Pro\s?\+?|Pro|i|s|5G))*)(?:\s+(?:Pro|Plus|5G))?',
  r'\bTecno\s+(?:Camon|Spark|Phantom|Pova)\s*\d{1,2}[A-Za-z]*(?:\s+(?:Pro|Premier|5G))*',
  r'\bInfinix\s+(?:Note|Hot|Zero|Smart|GT)\s*\d{0,2}[A-Za-z]*(?:\s+(?:Pro|Plus|5G))*',
  r'\bTCL\s+\d{1,2}[A-Za-z]?(?:\s+(?:Pro|Plus|5G))?',
  r'\bZTE\s+(?:Blade|Axon)\s*[A-Z0-9]{1,3}(?:\s+(?:Pro|Plus|Ultra|5G))*',
  r'\bLG\s+[A-Z]\d{1,3}[A-Za-z]*(?:\s+(?:ThinQ|Fit|Velvet|Wing|5G))*',
  // --- Laptops / PCs ---
  r'\bROG\s+(?:Strix|Zephyrus|Flow|Ally)\b',
  r'\bTUF\s+(?:Gaming\s+)?(?:A|F)\d{0,2}\b',
  r'\b(?:ThinkPad|ThinkBook|IdeaPad|Yoga|Legion|Vostro|Inspiron|Latitude|XPS|Alienware|Pavilion|EliteBook|ProBook|Spectre|Omen|ProDesk|EliteDesk|OptiPlex|ZenBook|VivoBook|Aspire|Nitro|Predator|ThinkCentre|IdeaCentre|Surface|Dynabook)\b',
  // --- Impresoras ---
  r'\b(?:LaserJet|DeskJet|OfficeJet|PageWide|DesignJet|Smart\s+Tank|EcoTank|WorkForce|SureColor|PictureMate|PIXMA|MAXIFY|imageCLASS|imageRUNNER|SELPHY|i-SENSYS|WorkCentre|VersaLink|AltaLink|Phaser|ECOSYS|TASKalfa|Aficio)\b',
  r'\b(?:DCP|MFC|HL)[-\s]?[A-Z]?\d{3,4}[A-Za-z]*\b',
  // --- Parlantes ---
  r'\bJBL\s+[A-Za-z0-9][A-Za-z0-9+\s.]{0,25}',
  r'\b(?:Flip|Charge|Boom|Xtreme|PartyBox|Pulse|Tune)\s*\d+(?:\.\d+)?(?:\s+(?:Pro|Plus|Lite|Max|Mini))?\b',
  r'\bSoundLink\s+[A-Za-z0-9+\s]{1,20}',
  r'\b(?:Emberton|Stanmore|Acton|Woburn|Kilburn|Willen|Tufton|Stockwell|Middleton)(?:\s+(?:II|III))?\b',
  r'\bSoundcore\s+[A-Za-z0-9+\s]{1,20}',
  r'\bBose\s+[A-Za-z0-9+\s]{1,25}',
  // --- Códigos Samsung (menos deseables que el nombre comercial) ---
  r'\bSM-[A-Z]\d{3,4}[A-Z0-9]*(?:/(?:DS|N|E|B))?\b',
];

class AnalizadorTextoDispositivo {
  const AnalizadorTextoDispositivo();

  DatosDetectadosDispositivo analizar(String textoOcr) {
    final texto = textoOcr.trim();
    if (texto.isEmpty) return const DatosDetectadosDispositivo();

    final normalizado = _normalizar(texto);
    final marca = _detectarMarca(texto, normalizado);

    String? modelo = _detectarModeloPorFamilia(texto);
    modelo ??= _detectarModeloEtiquetado(texto);
    if (modelo == null && marca != null) {
      modelo = _detectarModeloDesdeLineaDeMarca(texto, marca);
    }
    if (modelo != null) {
      modelo = _quitarMarcaDelInicio(modelo, marca);
    }

    return DatosDetectadosDispositivo(marca: marca, modelo: modelo);
  }

  // ---------------------------------------------------------------------------
  // Detección de marca
  // ---------------------------------------------------------------------------

  String? _detectarMarca(String original, String normalizado) {
    String? mejorMarca;
    var mejorPuntaje = 0.0;

    for (final def in _marcas) {
      var puntaje = 0.0;
      for (final alias in def.aliasMarca) {
        final p = _puntajeAlias(alias, normalizado, base: 12);
        if (p > puntaje) puntaje = p;
      }
      for (final alias in def.aliasFamilia) {
        final p = _puntajeAlias(alias, normalizado, base: 6);
        if (p > puntaje) puntaje = p;
      }
      if (puntaje > mejorPuntaje) {
        mejorPuntaje = puntaje;
        mejorMarca = def.nombre;
      }
    }

    return mejorMarca ?? _marcaEtiquetada(original);
  }

  double _puntajeAlias(String alias, String textoNorm,
      {required double base}) {
    final re = RegExp('(?<![a-z0-9])${RegExp.escape(alias)}(?![a-z0-9])');
    final matches = re.allMatches(textoNorm).toList();
    if (matches.isEmpty) return 0;

    var mejor = base + alias.length * 0.2 + (matches.length > 1 ? 0.5 : 0);
    for (final m in matches) {
      final antes = textoNorm.substring(0, m.start);
      final ultimoSalto = antes.lastIndexOf('\n');
      final inicioLinea = antes.substring(ultimoSalto + 1);
      if (inicioLinea.trim().isEmpty) mejor += 2;
      if (RegExp(
        r'(?:marca(?:\s*/\s*brand)?|brand|fabricante|manufacturer)\s*[:#]?\s*$',
      ).hasMatch(inicioLinea)) {
        mejor += 20;
      }
    }
    return mejor;
  }

  String? _marcaEtiquetada(String texto) {
    final re = RegExp(
      r'(?:marca(?:\s*/\s*brand)?|brand|fabricante|manufacturer)\s*[:#]\s*([^\n|,;]{2,40})',
      caseSensitive: false,
    );
    final m = re.firstMatch(texto);
    if (m == null) return null;

    var s = m.group(1)!.trim();
    s = s.split(RegExp(r'\s{2,}|\s[-–—]\s')).first;
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[\s:;,.|/_\-–—]+|[\s:;,|/_\-–—]+$'), '');
    if (s.length < 2 || s.length > 30) return null;
    if (!RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]').hasMatch(s)) return null;
    if (s == s.toUpperCase()) {
      s = s
          .split(' ')
          .map((p) => p.isEmpty
              ? p
              : p[0].toUpperCase() + p.substring(1).toLowerCase())
          .join(' ');
    }
    return s;
  }

  // ---------------------------------------------------------------------------
  // Detección de modelo
  // ---------------------------------------------------------------------------

  String? _detectarModeloPorFamilia(String texto) {
    for (final patron in _patronesModelo) {
      final re = RegExp(patron, caseSensitive: false, unicode: true);
      final m = re.firstMatch(texto);
      if (m == null) continue;
      final modelo = _limpiarModelo(_restoDeLinea(texto, m.start));
      if (modelo != null) return modelo;
    }
    return null;
  }

  String _restoDeLinea(String texto, int inicio) {
    final fin = texto.indexOf('\n', inicio);
    return texto.substring(inicio, fin == -1 ? texto.length : fin);
  }

  String? _detectarModeloEtiquetado(String texto) {
    final patrones = <RegExp>[
      // "Modelo: X" / "Model: X" en cualquier parte de la línea.
      RegExp(
        r'(?:modelo(?:\s+del?\s+(?:equipo|dispositivo|telefono))?|model(?:\s*(?:number|name|no\.?))?)\s*[:#]\s*([^\n|,;]+)',
        caseSensitive: false,
      ),
      // "Modelo X" al inicio de una línea (etiquetas de caja/etiqueta).
      RegExp(
        r'^[ \t]*(?:modelo(?:\s+del?\s+(?:equipo|dispositivo|telefono))?|model(?:\s*(?:number|name|no\.?))?)[ \t]*[:#.\-]?[ \t]+([^\n|,;]+)',
        caseSensitive: false,
        multiLine: true,
      ),
    ];

    for (final re in patrones) {
      for (final m in re.allMatches(texto)) {
        final modelo = _limpiarModelo(m.group(1) ?? '');
        if (modelo != null) return modelo;
      }
    }
    return null;
  }

  String? _detectarModeloDesdeLineaDeMarca(String texto, String marca) {
    final def = _marcas.firstWhere((d) => d.nombre == marca);
    final alias = [...def.aliasMarca, ...def.aliasFamilia]
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final linea in texto.split('\n')) {
      final lineaNorm = _normalizar(linea);
      for (final a in alias) {
        final re = RegExp('(?<![a-z0-9])${RegExp.escape(a)}(?![a-z0-9])');
        final m = re.firstMatch(lineaNorm);
        if (m == null) continue;
        final resto = '${linea.substring(0, m.start)} ${linea.substring(m.end)}';
        final modelo = _limpiarModelo(resto);
        if (modelo != null) return modelo;
      }
    }
    return null;
  }

  String? _quitarMarcaDelInicio(String modelo, String? marca) {
    if (marca == null) return modelo;
    final marcaNorm = _normalizar(marca);
    final modeloNorm = _normalizar(modelo);
    if (modeloNorm == marcaNorm) return null;
    if (modeloNorm.startsWith('$marcaNorm ')) {
      final resto = modelo.substring(marcaNorm.length).trim();
      final limpio = resto.replaceAll(RegExp(r'^[\s:;,.|/_\-–—]+'), '');
      return limpio.isEmpty ? null : limpio;
    }
    return modelo;
  }

  /// Limpia un fragmento candidato a modelo: corta datos accesorios
  /// (capacidad, color, IMEI, especificaciones), quita puntuación sobrante,
  /// limita la longitud y normaliza mayúsculas.
  String? _limpiarModelo(String entrada) {
    var s = entrada.replaceAll('\t', ' ').trim();
    if (s.isEmpty) return null;

    // Solo la primera línea.
    s = s.split('\n').first;

    // Separadores que normalmente inician otro dato.
    s = s.split(RegExp(r'\s*[|•·,;(\[]\s*')).first;
    s = s.split(RegExp(r'\s+[-–—]\s+')).first;
    s = s.split(RegExp(r'\s+/\s+')).first;

    // Quitar etiqueta inicial "Modelo:", "Model:", etc.
    s = s.replaceFirst(
      RegExp(
        r'^(?:modelo(?:\s+del?\s+(?:equipo|dispositivo|telefono))?|model(?:\s*(?:number|name|no\.?))?)\s*[:#.\-]?\s*',
        caseSensitive: false,
      ),
      '',
    );

    // Código de modelo Samsung al inicio ("SM-A528B/DS"): se conserva completo
    // aunque el corte de datos accesorios descarte "SM" en otras posiciones.
    final codigoInicial = RegExp(
      r'^(sm-[a-z]\d{3,4}[a-z0-9]*(?:/(?:ds|n|e|b))?)(?=$|[\s,;|•·(\[])',
      caseSensitive: false,
    ).firstMatch(s.trim());
    if (codigoInicial != null) {
      return codigoInicial.group(1)!.toUpperCase();
    }

    // Cortar en el primer dato accesorio (capacidad, color, specs, etc.).
    final corte = RegExp(
      r'(?:\b\d+(?:[.,]\d+)?\s?(?:gb|tb|mb)\b)'
      r'|(?:\b(?:imei|serial|serie|s/?n|fcc|cm|ce|sm|sku|ean|upc|color|colores|capacidad|almacenamiento|memoria|ram|rom|bateria|battery|pantalla|screen|display|camara|camera|procesador|processor|cpu|gpu|android|ios|windows|linux|chrome|intel|amd|ryzen|celeron|pentium|snapdragon|mediatek|dimensity|exynos|octa|quad|core|ssd|hdd|nvme|wifi|wi-fi|bluetooth|nfc|usb|hdmi|dual\s+sim|sim|esim|lte|modelo|model|marca|brand|smartphone|celular|telefono|movil|inalambrico|laptop|notebook|computadora|impresora|printer|multifuncional|parlante|speaker|bocina|portable|portatil|all-in-one|todo-en-uno|con|para|desde|hasta|por|sin|nuevo|nueva|original|liberado|desbloqueado|sellado|garantia|warranty|precio|precios|price|oferta|envio|gratis|caracteristicas|especificaciones|opiniones|review|reviews|analisis|comparativa|comparacion|specs|ficha|driver|drivers|firmware|manual|comprar|venta|vs|versus|seminuevo|usado|usada|segunda|mano|19\d{2}|20\d{2}|with|and|for|the|from|latest|download|free|of|in|on|at|to|by|an|as|or|is|are|was|were|be|been|it|its|this|that|these|those|you|your|we|our|they|their|has|have|had|can|could|will|would|should|may|might|must|do|does|did|who|which|what|when|where|why|how|all|any|more|most|some|such|only|also|into|than|then|there|here|about|after|before|between|during|under|over|since|while|if|but|not|so|up|out|off|down|again|once|very|just|too|own|same|other|another|each|every|few|many|much|several|find|detailed|technical|information|features|learn|get|best|top|deals|buy|shop|store|official|site|page|view|check|compare|full|phone|phones|device|devices|negro|negra|blanco|blanca|azul|plata|plateado|plateada|gris|dorado|dorada|verde|rosa|pink|morado|morada|rojo|roja|gold|silver|black|white|blue|gray|grey|green|purple|red|yellow|amarillo|titanio|titanium|grafito|graphite|midnight|starlight|obsidian|lavender|lavanda|menta|mint|crema|cream|nadir|beige|bronce|bronze)\b)',
      caseSensitive: false,
    );
    final m = corte.firstMatch(s);
    if (m != null) s = s.substring(0, m.start);

    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[\s:;,.|/_\-–—]+'), '');
    s = s.replaceAll(RegExp(r'[\s:;,|/_\-–—.]+$'), '');
    if (s.isEmpty || !RegExp(r'[A-Za-z0-9]').hasMatch(s)) return null;

    final palabras = s.split(' ').where((p) => p.isNotEmpty).take(7).join(' ');
    s = palabras.length > 48 ? palabras.substring(0, 48).trim() : palabras;
    if (s.isEmpty) return null;

    return _formatearSiTodoMayusculas(s);
  }

  String _formatearSiTodoMayusculas(String s) {
    if (!RegExp(r'[A-Za-z]').hasMatch(s)) return s;
    if (s != s.toUpperCase()) return s;

    const especiales = <String, String>{
      'IPHONE': 'iPhone',
      'IPAD': 'iPad',
      'MACBOOK': 'MacBook',
      'AIRPODS': 'AirPods',
      'GALAXY': 'Galaxy',
      'REDMI': 'Redmi',
      'XIAOMI': 'Xiaomi',
      'XPERIA': 'Xperia',
      'ECOTANK': 'EcoTank',
      'LASERJET': 'LaserJet',
      'DESKJET': 'DeskJet',
      'OFFICEJET': 'OfficeJet',
      'WORKFORCE': 'WorkForce',
      'SOUNDLINK': 'SoundLink',
      'SOUNDCORE': 'Soundcore',
      'THINKPAD': 'ThinkPad',
      'IDEAPAD': 'IdeaPad',
      'ZENBOOK': 'ZenBook',
      'VIVOBOOK': 'VivoBook',
      'ELITEBOOK': 'EliteBook',
      'PROBOOK': 'ProBook',
      'PRODESK': 'ProDesk',
      'ELITEDESK': 'EliteDesk',
      'OPTIPLEX': 'OptiPlex',
      'MATEBOOK': 'MateBook',
      'IMAGECLASS': 'imageCLASS',
      'IMAGERUNNER': 'imageRUNNER',
    };
    const siglas = <String>{
      'FE',
      'SE',
      'XPS',
      'OLED',
      'MFP',
      'LTE',
      'USB',
      'NFC',
      'GT',
      'ROG',
      'TUF',
      'JBL',
      'POCO',
      'HP',
      'DS',
      'PIXMA',
      'MAXIFY',
      'ECOSYS',
    };

    return s.split(' ').map((p) {
      final up = p.toUpperCase();
      if (especiales.containsKey(up)) return especiales[up]!;
      if (siglas.contains(up)) return up;
      // Códigos con guion, barra o "+" se conservan tal cual.
      if (RegExp(r'[-/+]').hasMatch(p)) return p;
      // Tokens que empiezan con dígito se conservan (5G, 4G, 9310...).
      if (RegExp(r'^\d').hasMatch(p)) return p;
      return p[0].toUpperCase() + p.substring(1).toLowerCase();
    }).join(' ');
  }

  // ---------------------------------------------------------------------------
  // Utilidades
  // ---------------------------------------------------------------------------

  String _normalizar(String s) {
    const conAcento = 'áàäâéèëêíìïîóòöôúùüûñç';
    const sinAcento = 'aaaaeeeeiiiioooouuuunc';
    final buffer = StringBuffer();
    for (final rune in s.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      final idx = conAcento.indexOf(ch);
      buffer.write(idx >= 0 ? sinAcento[idx] : ch);
    }
    return buffer.toString();
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_de_celulares/domain/analizador_busqueda_modelo.dart';
import 'package:hospital_de_celulares/domain/modelo_probable.dart';

void main() {
  group('extraerCodigosModelo', () {
    test('encuentra códigos Samsung, impresoras y audio', () {
      expect(
        extraerCodigosModelo('SAMSUNG\nModelo: SM-A528B/DS\nIMEI: 3569'),
        ['SM-A528B/DS'],
      );
      expect(
        extraerCodigosModelo('Brother DCP-L2550DW multifuncional'),
        ['DCP-L2550DW'],
      );
      expect(
        extraerCodigosModelo('Sony WH-1000XM5 audífonos'),
        ['WH-1000XM5'],
      );
      expect(extraerCodigosModelo('Samsung Galaxy A52s 5G'), isEmpty);
    });
  });

  group('construirConsultasBusqueda', () {
    test('prioriza el código cuando el OCR leyó SM-A528B/DS', () {
      final consultas = construirConsultasBusqueda(
        textoOcr: 'SAMSUNG\nModelo: SM-A528B/DS\nIMEI: 356938035643809',
        marca: 'Samsung',
        modelo: 'SM-A528B/DS',
      );
      expect(consultas.first, 'SM-A528B');
      expect(consultas.any((c) => c.contains('Galaxy')), isFalse);
    });

    test('usa marca y modelo comercial', () {
      final consultas = construirConsultasBusqueda(
        textoOcr: 'Samsung Galaxy A52s 5G',
        marca: 'Samsung',
        modelo: 'Galaxy A52s 5G',
      );
      expect(consultas, ['Samsung Galaxy A52s 5G']);
    });

    test('si solo hay marca, busca una pista de modelo en el texto', () {
      final consultas = construirConsultasBusqueda(
        textoOcr: 'SAMSUNG\nGalaxy A5\nDual SIM',
        marca: 'Samsung',
        modelo: null,
      );
      expect(consultas, hasLength(1));
      expect(consultas.first.toLowerCase(), contains('galaxy a5'));
    });

    test('sin datos no genera consultas', () {
      expect(
        construirConsultasBusqueda(textoOcr: 'Hola mundo', marca: null),
        isEmpty,
      );
    });
  });

  group('parsers de buscadores', () {
    const ddgHtml = '''
<div class="result results_links web-result"><div class="result__body">
  <h2 class="result__title">
    <a rel="nofollow" class="result__a" href="//duckduckgo.com/l/?uddg=x">Samsung Galaxy A52s 5G - Full phone specifications</a>
  </h2>
  <a class="result__snippet" href="//duckduckgo.com/l/?uddg=x">Samsung Galaxy A52s 5G Android smartphone. Announced Aug 2021. Features 6.5&quot; display.</a>
</div></div>
<div class="result results_links web-result"><div class="result__body">
  <h2 class="result__title">
    <a rel="nofollow" class="result__a" href="//duckduckgo.com/l/?uddg=y">Galaxy A52s 5G (SM-A528B) - Samsung Galaxy S II</a>
  </h2>
  <a class="result__snippet" href="//duckduckgo.com/l/?uddg=y">Galaxy A52s 5G (SM-A528B) Build Number : A528BXXSBGYI3 Android version : U (Android 14)</a>
</div></div>
''';

    test('extrae resultados de DuckDuckGo y decodifica entidades', () {
      final resultados = extraerResultadosDuckDuckGo(ddgHtml);
      expect(resultados, hasLength(2));
      expect(resultados[0].titulo,
          'Samsung Galaxy A52s 5G - Full phone specifications');
      expect(resultados[0].resumen, contains('6.5" display'));
      expect(resultados[1].titulo, contains('(SM-A528B)'));
    });

    test('extrae resultados de Bing', () {
      const bingHtml = '''
<li class="b_algo"><h2><a href="https://x">Samsung Galaxy A52s (SM-A528B) - Especificaciones</a></h2>
<p>Consulta las características técnicas y el precio del móvil.</p></li>
<li class="b_algo"><h2><a href="https://y">Samsung Galaxy A52s 5G: características</a></h2>
<div class="b_caption"><p>El Samsung Galaxy A52s 5G es un smartphone de gama media.</p></div></li>
''';
      final resultados = extraerResultadosBing(bingHtml);
      expect(resultados, hasLength(2));
      expect(resultados[0].titulo, contains('Galaxy A52s'));
      expect(resultados[1].resumen, contains('gama media'));
    });

    test('extrae sugerencias de Google Suggest', () {
      const cuerpo =
          '["samsung galaxy a52",["samsung galaxy a52","samsung galaxy a52s 5g","samsung galaxy a52s 5g precio bolivia"],[],{}]';
      expect(extraerSugerenciasGoogle(cuerpo), [
        'samsung galaxy a52',
        'samsung galaxy a52s 5g',
        'samsung galaxy a52s 5g precio bolivia',
      ]);
      expect(extraerSugerenciasGoogle('no es json'), isEmpty);
    });
  });

  group('candidatos probables', () {
    const resultados = <ResultadoBusquedaWeb>[
      ResultadoBusquedaWeb(
        titulo: 'Samsung Galaxy A52s 5G - Full phone specifications',
        resumen:
            'Samsung Galaxy A52s 5G Android smartphone. Announced Aug 2021.',
      ),
      ResultadoBusquedaWeb(
        titulo: 'Galaxy A52s 5G (SM-A528B) - Samsung Galaxy S II',
        resumen:
            'Galaxy A52s 5G (SM-A528B) Build Number : A528BXXSBGYI3 Android version : U',
      ),
      ResultadoBusquedaWeb(
        titulo: 'Samsung Galaxy A52 5G - Full phone specifications',
        resumen: 'Samsung Galaxy A52 5G Android smartphone. Announced Mar 2021.',
      ),
      ResultadoBusquedaWeb(
        titulo: 'Samsung Galaxy A52s (SM-A528B/DS 128GB/8GB) - Specs',
        resumen:
            'Learn about the Samsung Galaxy A52s SM-A528B/DS, a dual-SIM Android phone with a 6.5-inch display.',
      ),
      ResultadoBusquedaWeb(
        titulo: 'Compare Samsung Galaxy A52s 5G - GSMArena.com',
        resumen: 'Samsung Galaxy A52s 5G review and specifications.',
      ),
    ];

    test('resuelve SM-A528B como Samsung Galaxy A52s 5G', () {
      final candidatos = extraerCandidatosDeResultados(
        resultados,
        marcaEsperada: 'Samsung',
        modeloEsperado: 'SM-A528B/DS',
        textoReferencia: 'SAMSUNG\nModelo: SM-A528B/DS',
        consultas: ['SM-A528B'],
      );
      expect(candidatos, isNotEmpty);
      expect(candidatos.first.marca, 'Samsung');
      expect(candidatos.first.modelo, 'Galaxy A52s 5G');
      expect(candidatos.first.confianza, greaterThan(0.6));
      expect(
        candidatos.any((c) => c.modelo == 'Galaxy A52 5G'),
        isTrue,
      );
      // No debe proponer el código crudo como modelo comercial.
      expect(candidatos.any((c) => c.modelo.contains('SM-A528B')), isFalse);
    });

    test('no propone códigos internos SM como modelo comercial', () {
      const resultados = <ResultadoBusquedaWeb>[
        ResultadoBusquedaWeb(
          titulo: 'Samsung SM-A528B/DS - Especificaciones',
          resumen: 'Samsung SM-A528B/DS firmware y características.',
        ),
        ResultadoBusquedaWeb(
          titulo: 'Samsung Galaxy A52s 5G - Full phone specifications',
          resumen: 'Samsung Galaxy A52s 5G Android smartphone.',
        ),
      ];
      final candidatos = extraerCandidatosDeResultados(
        resultados,
        marcaEsperada: 'Samsung',
        modeloEsperado: 'SM-A528B/DS',
        consultas: const ['SM-A528B'],
      );
      expect(candidatos, isNotEmpty);
      expect(candidatos.any((c) => c.modelo.toUpperCase().contains('SM-')),
          isFalse);
      expect(candidatos.first.nombreCompleto, 'Samsung Galaxy A52s 5G');
    });

    test('limpia y extrae candidatos de sugerencias de Google', () {
      final sugerencias = [
        'samsung galaxy a52s 5g precio bolivia',
        'samsung galaxy a52s 5g',
        'samsung galaxy a52 4g y 5g diferencias',
        'samsung galaxy a52 128gb',
        'dcp-l2550dw driver',
      ];
      expect(
        limpiarConsultaSugerencia('samsung galaxy a52s 5g precio bolivia'),
        'samsung galaxy a52s 5g',
      );
      expect(
        limpiarConsultaSugerencia('dcp-l2550dw driver'),
        'dcp-l2550dw',
      );

      final candidatos = extraerCandidatosDeSugerencias(
        sugerencias,
        marcaEsperada: 'Samsung',
        modeloEsperado: 'SM-A528B/DS',
        textoReferencia: 'SAMSUNG\nModelo: SM-A528B/DS',
      );
      expect(candidatos, isNotEmpty);
      expect(candidatos.first.nombreCompleto, 'Samsung Galaxy A52s 5G');
      expect(
        candidatos.any((c) => c.modelo == 'Galaxy A52 4G'),
        isTrue,
      );
    });

    test('fusiona fuentes y sube la confianza si coinciden', () {
      const a = CandidatoModelo(
        marca: 'Samsung',
        modelo: 'Galaxy A52s 5G',
        confianza: 0.7,
        fuente: 'Búsqueda web',
      );
      const b = CandidatoModelo(
        marca: 'Samsung',
        modelo: 'Galaxy A52s 5G',
        confianza: 0.6,
        fuente: 'Google Suggest',
      );
      final fusion = fusionarCandidatos([a, b]);
      expect(fusion, hasLength(1));
      expect(fusion.first.confianza, greaterThan(0.7));
      expect(fusion.first.fuente, contains('Búsqueda web'));
      expect(fusion.first.fuente, contains('Google Suggest'));
    });

    test('extrae candidatos del texto visible de Google Lens', () {
      const textoLens = '''
Resultados de búsqueda
Coincidencias visuales
Samsung Galaxy A52s 5G
Celular Samsung Galaxy A52s 5G 128 GB
Funda para Galaxy A52s
Iniciar sesión
''';
      final candidatos = extraerCandidatosDeTexto(
        textoLens,
        marcaEsperada: 'Samsung',
        textoReferencia: 'SAMSUNG Galaxy A5',
      );
      expect(candidatos, isNotEmpty);
      expect(candidatos.first.nombreCompleto, 'Samsung Galaxy A52s 5G');
    });
  });

  group('formatearNombreVisible', () {
    test('formatea minúsculas y códigos', () {
      expect(formatearNombreVisible('galaxy a52s 5g'), 'Galaxy A52s 5G');
      expect(formatearNombreVisible('dcp-l2550dw'), 'DCP-L2550DW');
      expect(formatearNombreVisible('LaserJet Pro M404dn'),
          'LaserJet Pro M404dn');
      expect(formatearNombreVisible('redmi note 12 128gb'),
          'Redmi Note 12 128GB');
    });
  });

  group('normalizarComparacion y similitudTextos', () {
    test('normaliza acentos y separadores', () {
      expect(normalizarComparacion('  Galaxy A52s-5G ¡Oferta! '),
          'galaxy a52s 5g oferta');
    });

    test('similitud por tokens', () {
      expect(
        similitudTextos('Samsung Galaxy A52s 5G', 'Samsung Galaxy A52s'),
        greaterThan(0.7),
      );
      expect(similitudTextos('Samsung Galaxy', 'HP LaserJet'), 0);
    });
  });
}

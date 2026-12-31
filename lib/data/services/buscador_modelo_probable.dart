import 'package:dio/dio.dart';

import '../../domain/analizador_busqueda_modelo.dart';

/// Busca en la web el modelo probable de un equipo a partir del texto leído
/// por OCR (por ejemplo un código `SM-A528B`, o un nombre parcial como
/// `Samsung Galaxy A5`).
///
/// Imita el comportamiento de Google Lens: usa lo que se ve en la foto para
/// consultar buscadores públicos (DuckDuckGo HTML, con Bing de respaldo) y el
/// autocompletado de Google, y devuelve candidatos ordenados por coincidencia.
class BuscadorModeloProbable {
  BuscadorModeloProbable({Dio? dio}) : _dio = dio ?? _crearDio();

  final Dio _dio;

  static const _userAgent =
      'Mozilla/5.0 (Linux; Android 14; SM-A528B) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  static Dio _crearDio() {
    return Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 7),
      sendTimeout: const Duration(seconds: 7),
      receiveTimeout: const Duration(seconds: 9),
      responseType: ResponseType.plain,
      followRedirects: true,
      maxRedirects: 5,
      validateStatus: (status) => status != null && status < 500,
      headers: {
        'User-Agent': _userAgent,
        'Accept-Language': 'es-ES,es;q=0.9,en;q=0.6',
      },
    ));
  }

  /// Busca candidatos de marca/modelo. Nunca lanza excepción: si no hay red o
  /// los buscadores fallan devuelve una lista vacía con `huboErrorRed`.
  Future<ResultadoBusquedaModelo> buscar({
    required String textoOcr,
    String? marca,
    String? modelo,
  }) async {
    final consultas = construirConsultasBusqueda(
      textoOcr: textoOcr,
      marca: marca,
      modelo: modelo,
    );
    if (consultas.isEmpty) return const ResultadoBusquedaModelo();

    // Se lanzan en paralelo: una petición web por consulta + sugerencias.
    final futurosWeb = consultas.map(_buscarEnBuscadores).toList();
    final futurasSugerencias = _buscarSugerencias(consultas.last);

    final respuestasWeb = await Future.wait(futurosWeb);
    final sugerencias = await futurasSugerencias;

    final resultadosWeb = <ResultadoBusquedaWeb>[];
    var algunaWebOk = false;
    for (final lista in respuestasWeb) {
      if (lista == null) continue;
      algunaWebOk = true;
      resultadosWeb.addAll(lista);
    }

    final candidatosWeb = extraerCandidatosDeResultados(
      resultadosWeb,
      marcaEsperada: marca,
      modeloEsperado: modelo ?? '',
      textoReferencia: textoOcr,
      fuente: 'Búsqueda web',
      consultas: consultas,
    );
    final candidatosSugerencias = extraerCandidatosDeSugerencias(
      sugerencias ?? const [],
      marcaEsperada: marca,
      modeloEsperado: modelo ?? '',
      textoReferencia: textoOcr,
      fuente: 'Google Suggest',
      consultas: consultas,
    );

    final fusionados = fusionarCandidatos([
      ...candidatosWeb,
      ...candidatosSugerencias,
    ]);

    return ResultadoBusquedaModelo(
      candidatos: fusionados.take(6).toList(),
      consultas: consultas,
      huboErrorRed: !algunaWebOk && sugerencias == null,
    );
  }

  /// Prueba DuckDuckGo y, si no devuelve resultados, Bing.
  Future<List<ResultadoBusquedaWeb>?> _buscarEnBuscadores(
    String consulta,
  ) async {
    var huboAlgunIntento = false;
    try {
      final ddg = await _consultarDuckDuckGo(consulta);
      huboAlgunIntento = true;
      if (ddg.isNotEmpty) return ddg;
    } catch (_) {
      // Se intenta el siguiente buscador.
    }
    try {
      final bing = await _consultarBing(consulta);
      huboAlgunIntento = true;
      return bing;
    } catch (_) {
      return huboAlgunIntento ? const [] : null;
    }
  }

  Future<List<ResultadoBusquedaWeb>> _consultarDuckDuckGo(
    String consulta,
  ) async {
    final resp = await _dio.get<String>(
      'https://html.duckduckgo.com/html/',
      queryParameters: {'q': consulta, 'kl': 'wt-wt'},
    );
    if (resp.statusCode != 200) {
      throw DioException(
        requestOptions: resp.requestOptions,
        message: 'DuckDuckGo respondió ${resp.statusCode}',
      );
    }
    return extraerResultadosDuckDuckGo(resp.data ?? '');
  }

  Future<List<ResultadoBusquedaWeb>> _consultarBing(String consulta) async {
    final resp = await _dio.get<String>(
      'https://www.bing.com/search',
      queryParameters: {'q': consulta, 'setlang': 'es'},
    );
    if (resp.statusCode != 200) {
      throw DioException(
        requestOptions: resp.requestOptions,
        message: 'Bing respondió ${resp.statusCode}',
      );
    }
    return extraerResultadosBing(resp.data ?? '');
  }

  Future<List<String>?> _buscarSugerencias(String consulta) async {
    try {
      final resp = await _dio.get<String>(
        'https://suggestqueries.google.com/complete/search',
        queryParameters: {
          'client': 'firefox',
          'hl': 'es',
          'gl': 'bo',
          'q': consulta,
        },
      );
      if (resp.statusCode != 200) return null;
      return extraerSugerenciasGoogle(resp.data ?? '');
    } catch (_) {
      return null;
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/analizador_busqueda_modelo.dart';
import '../../domain/modelo_probable.dart';

/// Búsqueda visual con Google Lens dentro de la app.
///
/// Sube la foto a `lens.google.com` desde una página local (la petición no
/// lleva cabecera `Origin`, igual que la app de Lens) y muestra los resultados
/// oficiales de Google. Mientras tanto, lee el texto visible de la página de
/// resultados para proponer el modelo detectado; el usuario puede aplicarlo
/// con un toque.
class LensScreen extends StatefulWidget {
  const LensScreen({
    super.key,
    required this.imagenBytes,
    this.marcaEsperada,
    this.textoReferencia = '',
  });

  final Uint8List imagenBytes;
  final String? marcaEsperada;
  final String textoReferencia;

  @override
  State<LensScreen> createState() => _LensScreenState();
}

enum _EstadoLens {
  preparando,
  esperandoResultados,
  detectado,
  sinDeteccion,
  bloqueado,
  error,
}

class _LensScreenState extends State<LensScreen> {
  late final WebViewController _controller;

  _EstadoLens _estado = _EstadoLens.preparando;
  CandidatoModelo? _candidato;
  String? _mensajeError;
  String? _rutaHtmlTemporal;

  /// Evita lanzar dos sondeos simultáneos sobre la página de resultados.
  bool _analizandoPagina = false;

  /// Se incrementa al reintentar para invalidar sondeos anteriores.
  int _generacion = 0;

  static const double _altoBarraEstado = 62;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'LensPuente',
        onMessageReceived: (mensaje) => _onMensajePuente(mensaje.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: _onPageStarted,
          onPageFinished: _onPageFinished,
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              // Los errores de subrecursos no deben tumbar la pantalla.
              if (_estado == _EstadoLens.preparando ||
                  _estado == _EstadoLens.esperandoResultados) {
                _generacion++;
                setState(() {
                  _estado = _EstadoLens.error;
                  _mensajeError =
                      'No se pudo cargar Google Lens (${error.description}). '
                      'Revisa tu conexión a internet.';
                });
              }
            }
          },
        ),
      );
    _iniciarEnvio();
  }

  @override
  void dispose() {
    final ruta = _rutaHtmlTemporal;
    if (ruta != null) {
      try {
        final f = File(ruta);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {
        // Archivo temporal: si no se puede borrar, no afecta la pantalla.
      }
    }
    super.dispose();
  }

  void _onMensajePuente(String mensaje) {
    if (!mounted) return;
    if (mensaje == 'enviado') return;
    if (mensaje.startsWith('error:')) {
      _generacion++;
      setState(() {
        _estado = _EstadoLens.error;
        _mensajeError =
            'No se pudo preparar la foto para Lens: ${mensaje.substring(6)}';
      });
    }
  }

  Future<void> _iniciarEnvio() async {
    final gen = ++_generacion;
    try {
      final html = _construirHtmlSubida(widget.imagenBytes);
      final archivo = File(
        '${Directory.systemTemp.path}/lens_upload_'
        '${DateTime.now().microsecondsSinceEpoch}.html',
      );
      await archivo.writeAsString(html, flush: true);
      _rutaHtmlTemporal = archivo.path;
      if (!mounted || gen != _generacion) return;
      await _controller.loadFile(archivo.path);
    } catch (e) {
      if (!mounted || gen != _generacion) return;
      setState(() {
        _estado = _EstadoLens.error;
        _mensajeError = 'No se pudo iniciar Google Lens: $e';
      });
    }
  }

  void _reiniciar() {
    _analizandoPagina = false;
    setState(() {
      _estado = _EstadoLens.preparando;
      _candidato = null;
      _mensajeError = null;
    });
    _iniciarEnvio();
  }

  void _onPageStarted(String url) {
    final u = url.toLowerCase();
    if (u.contains('google.com/sorry') || u.contains('sorry/index')) {
      _generacion++;
      if (!mounted) return;
      setState(() {
        _estado = _EstadoLens.bloqueado;
        _analizandoPagina = false;
      });
    }
  }

  void _onPageFinished(String url) {
    final u = url.toLowerCase();
    if (u.startsWith('file:')) return;
    final esGoogle = u.contains('google.') || u.contains('lens.google');
    if (!esGoogle || !mounted) return;
    if (_estado == _EstadoLens.preparando) {
      setState(() => _estado = _EstadoLens.esperandoResultados);
    }
    _analizarPaginaDeResultados(_generacion);
  }

  Future<void> _analizarPaginaDeResultados(int gen) async {
    if (_analizandoPagina) return;
    _analizandoPagina = true;
    try {
      // La página de resultados de Google se pinta con JavaScript: se sondea
      // el texto visible hasta encontrar un modelo o agotar los intentos.
      for (var intento = 0; intento < 14; intento++) {
        await Future.delayed(Duration(milliseconds: intento == 0 ? 1200 : 1500));
        if (!mounted || gen != _generacion) return;
        if (_estado == _EstadoLens.bloqueado ||
            _estado == _EstadoLens.error ||
            _estado == _EstadoLens.detectado) {
          return;
        }

        String texto;
        try {
          final raw = await _controller.runJavaScriptReturningResult(
            'document.body ? document.body.innerText : ""',
          );
          texto = _decodificarResultadoJs(raw);
        } catch (_) {
          continue;
        }
        if (texto.trim().isEmpty) continue;

        if (_pareceBloqueo(texto)) {
          if (!mounted || gen != _generacion) return;
          setState(() {
            _estado = _EstadoLens.bloqueado;
            _mensajeError = null;
          });
          return;
        }

        final candidatos = extraerCandidatosDeTexto(
          texto,
          marcaEsperada: widget.marcaEsperada,
          textoReferencia: widget.textoReferencia,
          fuente: 'Google Lens',
        );
        if (candidatos.isNotEmpty) {
          final mejor = candidatos.first;
          if (!mounted || gen != _generacion) return;
          setState(() {
            _candidato = mejor;
            _estado = _EstadoLens.detectado;
          });
          return;
        }
      }

      if (!mounted || gen != _generacion) return;
      if (_estado == _EstadoLens.esperandoResultados) {
        setState(() => _estado = _EstadoLens.sinDeteccion);
      }
    } finally {
      if (gen == _generacion) _analizandoPagina = false;
    }
  }

  bool _pareceBloqueo(String texto) {
    final t = texto.toLowerCase();
    const senales = [
      'that’s an error',
      "that's an error",
      'no tienes acceso a esta página',
      'do not have access to this page',
      'before you continue',
      'antes de continuar',
      'detectamos tráfico inusual',
      'unusual traffic',
      'recaptcha',
      'our systems have detected',
    ];
    return senales.any(t.contains);
  }

  String _decodificarResultadoJs(dynamic raw) {
    final s = raw?.toString() ?? '';
    if (s.isEmpty) return '';
    final trimmed = s.trim();
    try {
      final decodificado = jsonDecode(trimmed);
      if (decodificado is String) return decodificado;
    } catch (_) {
      // No era JSON: se devuelve tal cual.
    }
    return s;
  }

  String _construirHtmlSubida(Uint8List bytes) {
    final b64 = base64Encode(bytes);
    final mime = _detectarMime(bytes);
    final extension = mime == 'image/png' ? 'png' : 'jpg';
    final stcs = DateTime.now().millisecondsSinceEpoch;
    return '''<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Google Lens</title>
<style>
  html, body { margin: 0; height: 100%; font-family: sans-serif; }
  body { display: flex; align-items: center; justify-content: center; background: #ffffff; color: #334155; padding: 24px; box-sizing: border-box; text-align: center; }
  p { font-size: 16px; line-height: 1.4; }
</style>
</head>
<body>
<p id="estado">Preparando la foto para Google Lens…</p>
<form id="formLens" method="POST" enctype="multipart/form-data"
      action="https://lens.google.com/v3/upload?stcs=$stcs&ep=gisbubb&hl=es"
      style="display:none">
  <input type="file" name="encoded_image" id="archivo" accept="image/*">
</form>
<script>
(function () {
  function avisar(mensaje) {
    try {
      if (window.LensPuente && window.LensPuente.postMessage) {
        window.LensPuente.postMessage(mensaje);
      }
    } catch (e) {}
  }
  try {
    var b64 = "$b64";
    var binario = atob(b64);
    var bytes = new Uint8Array(binario.length);
    for (var i = 0; i < binario.length; i++) {
      bytes[i] = binario.charCodeAt(i);
    }
    var archivo = new File([bytes], "foto.$extension", { type: "$mime" });
    var transferencia = new DataTransfer();
    transferencia.items.add(archivo);
    document.getElementById("archivo").files = transferencia.files;
    document.getElementById("estado").textContent =
      "Enviando la foto a Google Lens…";
    avisar("enviado");
    document.getElementById("formLens").submit();
  } catch (e) {
    document.getElementById("estado").textContent =
      "No se pudo preparar la imagen: " + e;
    avisar("error:" + e);
  }
})();
</script>
</body>
</html>''';
  }

  String _detectarMime(Uint8List bytes) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.center_focus_strong, color: Colors.white),
            SizedBox(width: 8),
            Text('Google Lens'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reintentar',
            icon: const Icon(Icons.refresh),
            onPressed: _reiniciar,
          ),
        ],
        // La barra de estado va pegada al AppBar (encima del WebView) para que
        // siempre quede visible, incluso cuando los resultados ocupan toda la
        // pantalla en móviles pequeños.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(_altoBarraEstado),
          child: _BarraEstadoLens(
            estado: _estado,
            candidato: _candidato,
            mensajeError: _mensajeError,
            alto: _altoBarraEstado,
            onUsar: (c) => Navigator.of(context).pop(c),
            onReintentar: _reiniciar,
            onVolver: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: WebViewWidget(controller: _controller)),
          if (_estado == _EstadoLens.preparando)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.white,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barra de estado de Google Lens mostrada debajo del AppBar.
class _BarraEstadoLens extends StatelessWidget {
  const _BarraEstadoLens({
    required this.estado,
    required this.candidato,
    required this.mensajeError,
    required this.alto,
    required this.onUsar,
    required this.onReintentar,
    required this.onVolver,
  });

  final _EstadoLens estado;
  final CandidatoModelo? candidato;
  final String? mensajeError;
  final double alto;
  final ValueChanged<CandidatoModelo> onUsar;
  final VoidCallback onReintentar;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context) {
    final Widget contenido;
    Color fondo;
    switch (estado) {
      case _EstadoLens.preparando:
      case _EstadoLens.esperandoResultados:
        fondo = AppColors.primaryDark;
        contenido = Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                estado == _EstadoLens.preparando
                    ? 'Preparando la foto para Google Lens…'
                    : 'Buscando el modelo en Google Lens…',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ],
        );
        break;

      case _EstadoLens.detectado:
        fondo = AppColors.surface;
        final c = candidato;
        contenido = c == null
            ? const Text('Sin resultados')
            : Row(
                children: [
                  const Icon(Icons.check_circle,
                      color: AppColors.success, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Detectado por Google Lens',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          c.nombreCompleto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => onUsar(c),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Usar'),
                  ),
                ],
              );
        break;

      case _EstadoLens.sinDeteccion:
        fondo = AppColors.surfaceVariant;
        contenido = Row(
          children: [
            const Icon(Icons.info_outline,
                size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'No se detectó el modelo automáticamente. Revisa los '
                'resultados o vuelve e ingrésalo a mano.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(width: 4),
            TextButton(onPressed: onVolver, child: const Text('Volver')),
          ],
        );
        break;

      case _EstadoLens.bloqueado:
        fondo = const Color(0xFFFEF3C7);
        contenido = Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                size: 20, color: Color(0xFFB45309)),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Google Lens pidió verificación o no mostró los resultados.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Color(0xFF78350F)),
              ),
            ),
            const SizedBox(width: 4),
            TextButton(onPressed: onReintentar, child: const Text('Reintentar')),
          ],
        );
        break;

      case _EstadoLens.error:
        fondo = const Color(0xFFFEE2E2);
        contenido = Row(
          children: [
            const Icon(Icons.error_outline, size: 20, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                mensajeError ?? 'Ocurrió un error al usar Google Lens.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D)),
              ),
            ),
            const SizedBox(width: 4),
            TextButton(onPressed: onReintentar, child: const Text('Reintentar')),
          ],
        );
        break;
    }

    return Material(
      color: fondo,
      elevation: estado == _EstadoLens.detectado ? 2 : 0,
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: contenido,
        ),
      ),
    );
  }
}

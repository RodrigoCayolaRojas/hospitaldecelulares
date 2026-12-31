import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/analizador_texto_dispositivo.dart';

/// Resultado de escanear una imagen con OCR.
class ResultadoEscaneoDispositivo {
  final String textoReconocido;
  final String? marca;
  final String? modelo;

  /// Bytes de la foto analizada (para mostrarla y reutilizarla en Lens).
  final Uint8List? imagenBytes;

  const ResultadoEscaneoDispositivo({
    required this.textoReconocido,
    this.marca,
    this.modelo,
    this.imagenBytes,
  });

  bool get hayDeteccion => marca != null || modelo != null;
}

/// Escanea un equipo con la cámara (o una imagen de la galería) usando
/// reconocimiento de texto de Google ML Kit (el mismo OCR on-device de Lens)
/// y extrae marca y modelo con [AnalizadorTextoDispositivo].
class EscaneoDispositivoService {
  EscaneoDispositivoService({
    ImagePicker? picker,
    AnalizadorTextoDispositivo? analizador,
  })  : _picker = picker ?? ImagePicker(),
        _analizador = analizador ?? const AnalizadorTextoDispositivo();

  final ImagePicker _picker;
  final AnalizadorTextoDispositivo _analizador;

  /// Abre la cámara o la galería y analiza la imagen.
  /// Devuelve `null` si el usuario cancela la selección.
  Future<ResultadoEscaneoDispositivo?> escanear({
    ImageSource origen = ImageSource.camera,
  }) async {
    final foto = await _picker.pickImage(
      source: origen,
      imageQuality: 92,
      maxWidth: 2400,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (foto == null) return null;

    final archivo = File(foto.path);
    try {
      return await escanearArchivo(archivo);
    } finally {
      // Las fotos tomadas por la app son temporales; las de galería no se tocan.
      if (origen == ImageSource.camera) {
        try {
          if (await archivo.exists()) await archivo.delete();
        } catch (_) {
          // Si no se puede borrar la temporal, no afecta el resultado.
        }
      }
    }
  }

  /// Ejecuta OCR sobre un archivo de imagen y extrae marca/modelo.
  Future<ResultadoEscaneoDispositivo> escanearArchivo(File archivo) async {
    final bytes = await archivo.readAsBytes();
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final input = InputImage.fromFilePath(archivo.path);
      final reconocido = await recognizer.processImage(input);
      final datos = _analizador.analizar(reconocido.text);
      return ResultadoEscaneoDispositivo(
        textoReconocido: reconocido.text,
        marca: datos.marca,
        modelo: datos.modelo,
        imagenBytes: bytes,
      );
    } finally {
      await recognizer.close();
    }
  }
}

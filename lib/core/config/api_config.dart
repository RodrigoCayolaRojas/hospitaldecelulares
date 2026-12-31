/// Configuración de conexión al backend FastAPI
/// (repo: projects/Hospital-De-Celulares/backend).
///
/// El backend corre con `uvicorn app.main:app` y expone `/api/v1/...`.
class ApiConfig {
  ApiConfig._();

  /// Si es `true`, la app habla con el backend REST; si es `false`,
  /// usa el [MockOrdenRepository] en memoria (útil para demos sin servidor).
  static const bool useApi = true;

  /// URL base del backend.
  ///
  /// - Emulador Android: usa `10.0.2.2` para llegar al localhost de tu PC.
  /// - Dispositivo físico: usa la IP de tu PC en la LAN (ej. 192.168.1.X).
  /// - iOS simulador / desktop / web: `localhost` funciona.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const Duration connectTimeout = Duration(seconds: 5);
  static const Duration receiveTimeout = Duration(seconds: 10);
}

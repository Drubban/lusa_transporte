/// Configuracion fija de la app. La direccion del servidor se puede cambiar
/// desde la pantalla de Ajustes; aqui solo vive el valor por defecto.
class AppConfig {
  AppConfig._();

  /// Panel Lusa servido por Tailscale en el puerto 5080.
  static const String defaultServerUrl = 'http://100.88.212.32:5080';

  /// Secreto para firmar peticiones (HMAC). Debe coincidir con
  /// APP_SIGNATURE_SECRET del servidor. Se inyecta al compilar:
  /// flutter build apk --dart-define=APP_SIGNATURE_SECRET=...
  static const String signatureSecret = String.fromEnvironment('APP_SIGNATURE_SECRET');

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 60);

  /// Lado mayor de la foto que se envia (el servidor la vuelve a reducir).
  static const double photoMaxSide = 1600;
  static const int photoQuality = 72;

  static const String appName = 'Lusa Sistemas';
}

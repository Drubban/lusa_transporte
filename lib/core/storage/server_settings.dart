import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// Direccion del servidor elegida por el usuario (se conserva entre sesiones).
class ServerSettings {
  static const _key = 'server_url';

  String _serverUrl = AppConfig.defaultServerUrl;

  String get serverUrl => _serverUrl;

  /// Raiz de la API: http://host:puerto/api
  String get apiBaseUrl => '$_serverUrl/api';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = normalize(prefs.getString(_key) ?? AppConfig.defaultServerUrl);
  }

  Future<void> save(String url) async {
    _serverUrl = normalize(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _serverUrl);
  }

  /// Acepta "100.88.212.32:5080" o "http://.../api/" y lo deja como http://host:puerto
  static String normalize(String input) {
    var url = input.trim();
    if (url.isEmpty) return AppConfig.defaultServerUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/api')) {
      url = url.substring(0, url.length - 4);
    }
    return url;
  }
}

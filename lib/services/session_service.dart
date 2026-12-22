import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/secure_store.dart';
import '../core/storage/server_settings.dart';
import '../data/models/json_utils.dart';
import '../data/models/usuario.dart';

/// Sesion del usuario: login, token, expiracion y cierre de sesion.
class SessionService extends ChangeNotifier {
  SessionService({required this.settings, SecureStore? store}) : _store = store ?? SecureStore() {
    api = ApiClient(settings: settings, tokenProvider: () async => _token);
    api.onUnauthorized = () => _expire('Tu sesion expiro. Inicia sesion de nuevo.');
  }

  final ServerSettings settings;
  final SecureStore _store;
  late final ApiClient api;

  String? _token;
  Usuario? _user;
  bool _ready = false;
  String? _notice;

  bool get ready => _ready;
  bool get isLoggedIn => _token != null && _user != null;
  Usuario? get user => _user;

  /// Mensaje para la pantalla de login (por ejemplo, sesion expirada).
  String? takeNotice() {
    final value = _notice;
    _notice = null;
    return value;
  }

  Future<void> restore() async {
    await settings.load();
    try {
      final token = await _store.token();
      final userJson = await _store.userJson();
      final expires = await _store.expiresAt();
      if (token != null && userJson != null && (expires == null || expires.isAfter(DateTime.now()))) {
        _token = token;
        _user = Usuario.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
      } else if (token != null) {
        await _store.clear();
        _notice = 'Tu sesion expiro. Inicia sesion de nuevo.';
      }
    } catch (_) {
      // Almacenamiento corrupto o llave cambiada: se pide login otra vez
      await _store.clear();
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final body = await api.post('/login', body: {
      'nombre_usuario': username.trim(),
      'password': password,
      'dispositivo': await _deviceName(),
    });
    final data = jMap(body);
    final token = jStr(data?['token']);
    final userMap = jMap(data?['usuario']);
    if (token == null || userMap == null) {
      throw ApiException('Respuesta inesperada del servidor.');
    }
    final user = Usuario.fromJson(userMap);
    await _store.saveSession(token: token, userJson: jsonEncode(user.toJson()), expiresAt: jStr(data?['expira_en']));
    _token = token;
    _user = user;
    notifyListeners();
  }

  /// Vuelve a leer el perfil para aplicar cambios de rol o permisos hechos en el panel.
  /// Si no hay conexion se conserva el perfil guardado.
  Future<void> refreshProfile() async {
    if (_token == null) return;
    try {
      final body = jMap(await api.get('/perfil'));
      final userMap = jMap(body?['data']) ?? body;
      if (userMap == null || userMap['id'] == null) return;
      final user = Usuario.fromJson(userMap);
      await _store.saveSession(token: _token!, userJson: jsonEncode(user.toJson()), expiresAt: (await _store.expiresAt())?.toIso8601String());
      _user = user;
      notifyListeners();
    } catch (_) {
      // Sin conexion o error temporal: se sigue con el perfil local
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null) await api.post('/logout');
    } catch (_) {
      // Sin conexion igual se cierra la sesion local
    }
    await _store.clear();
    _token = null;
    _user = null;
    notifyListeners();
  }

  void _expire(String message) {
    if (_token == null) return;
    _notice = message;
    _token = null;
    _user = null;
    _store.clear();
    notifyListeners();
  }

  /// Nombre estable por celular: el servidor guarda un token por dispositivo.
  Future<String> _deviceName() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('device_id');
    if (id == null) {
      final random = Random.secure();
      id = 'movil-${List.generate(8, (_) => random.nextInt(16).toRadixString(16)).join()}';
      await prefs.setString('device_id', id);
    }
    return id;
  }
}

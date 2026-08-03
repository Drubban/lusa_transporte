import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_endpoints.dart';

class AuthService {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));

  Future<Map<String, dynamic>> login(String usuario, String password) async {
    try {
      final response = await _dio.post('/login', data: {
        'nombre_usuario': usuario,
        'password': password,
      });
if (response.statusCode == 200) {
  final token = response.data['token'];
  await SharedPreferences.getInstance().then((prefs) => prefs.setString('token', token));
  print('Token guardado: $token');
}

      if (response.statusCode == 200) {
        final data = response.data;
        final token = data['token'];
        final user = data['usuario'];

        // Guardar token localmente
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        await prefs.setString('user_data', jsonEncode(user));

        return {'success': true, 'user': user, 'token': token};
      } else {
        return {'success': false, 'message': 'Error en el servidor'};
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        return {'success': false, 'message': 'Credenciales incorrectas'};
      }
      return {'success': false, 'message': 'Error de conexión: ${e.message}'};
    }
  }

  Future<void> logout() async {
    final token = await getToken();
    if (token != null) {
      try {
        await _dio.post('/logout',
            options: Options(headers: {'Authorization': 'Bearer $token'}));
      } catch (e) {
        print('Error al cerrar sesión: $e');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    if (userData != null) {
      return jsonDecode(userData);
    }
    return null;
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null;
  }
}
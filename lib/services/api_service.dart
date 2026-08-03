// lib/services/api_service.dart
import 'package:dio/dio.dart';
import 'package:lusa_transporte/core/constants/api_endpoints.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));

  ApiService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');
          print('Token usado: $token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  // Login (ya lo tienes, pero lo incluyo como referencia)
  Future<Response> login(String usuario, String password) async {
    return await _dio.post(
      ApiEndpoints.login,
      data: {'nombre_usuario': usuario, 'password': password},
    );
  }

  Future<Response> getAsignaciones() async {
    try {
      final response = await _dio.get(ApiEndpoints.asignaciones);
      print(
        'Respuesta asignaciones: ${response.statusCode} - ${response.data}',
      );
      return response;
    } catch (e) {
      print('Error en getAsignaciones: $e');
      if (e is DioException) {
        print('Status code: ${e.response?.statusCode}');
        print('Response data: ${e.response?.data}');
      }
      rethrow;
    }
  }

  Future<void> guardarMantenimiento(Map<String, dynamic> data) async {
    await _dio.post(ApiEndpoints.guardarMantenimiento, data: data);
  }

  Future<void> guardarCapacitacion(Map<String, dynamic> data) async {
    await _dio.post(ApiEndpoints.guardarCapacitacion, data: data);
  }

  // Registrar movimiento (entrada/salida)
  Future<void> registrarMovimiento(Map<String, dynamic> data) async {
    await _dio.post(ApiEndpoints.registrarMovimiento, data: data);
  }
}

// lib/services/api_client.dart
import 'package:dio/dio.dart';
import 'package:lusa_transporte/core/constants/api_endpoints.dart';
import '../services/auth_service.dart';

class ApiClient {
  static Dio get dio {
    final dio = Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await AuthService.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
    ));
    return dio;
  }
}
import 'dart:convert';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/server_settings.dart';
import 'api_exception.dart';
import 'request_signer.dart';

/// Cliente HTTP unico de la app:
/// - agrega el token de sesion y la firma HMAC de cada peticion,
/// - envia JSON ya codificado (la firma debe cubrir exactamente los bytes enviados),
/// - convierte cualquier error en [ApiException].
class ApiClient {
  ApiClient({
    required ServerSettings settings,
    required Future<String?> Function() tokenProvider,
    RequestSigner? signer,
  })  : _settings = settings,
        _tokenProvider = tokenProvider,
        _signer = signer ?? RequestSigner(AppConfig.signatureSecret) {
    _dio = Dio(BaseOptions(
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.receiveTimeout,
      headers: {'Accept': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(onRequest: _prepare));
  }

  final ServerSettings _settings;
  final Future<String?> Function() _tokenProvider;
  final RequestSigner _signer;
  late final Dio _dio;

  /// Se invoca cuando el servidor responde que la sesion ya no es valida.
  void Function()? onUnauthorized;

  bool get signsRequests => _signer.enabled;

  Future<void> _prepare(RequestOptions options, RequestInterceptorHandler handler) async {
    options.baseUrl = _settings.apiBaseUrl;
    final token = await _tokenProvider();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    if (_signer.enabled) {
      final body = options.data is String ? options.data as String : '';
      options.headers.addAll(_signer.headers(method: options.method, path: options.uri.path, body: body));
    }
    handler.next(options);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) => _send(() => _dio.post(
        path,
        data: jsonEncode(body ?? const {}),
        options: Options(contentType: Headers.jsonContentType),
      ));

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) => _send(() => _dio.patch(
        path,
        data: jsonEncode(body ?? const {}),
        options: Options(contentType: Headers.jsonContentType),
      ));

  /// Descarga binaria (PDF).
  Future<List<int>> getBytes(String path, {Map<String, dynamic>? query}) async {
    final response = await _send(() => _dio.get<List<int>>(
          path,
          queryParameters: _clean(query),
          options: Options(responseType: ResponseType.bytes),
        ));
    return (response as List<int>?) ?? <int>[];
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (error) {
      final exception = ApiException.fromDio(_decodeBinaryError(error));
      if (exception.isUnauthorized) {
        onUnauthorized?.call();
      }
      throw exception;
    }
  }

  /// En descargas binarias el error llega como bytes: se decodifica a JSON.
  DioException _decodeBinaryError(DioException error) {
    final response = error.response;
    if (response == null || response.data is! List<int>) return error;
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.data as List<int>));
    } catch (_) {
      decoded = null;
    }
    return DioException(
      requestOptions: error.requestOptions,
      response: Response<dynamic>(
        requestOptions: response.requestOptions,
        data: decoded,
        statusCode: response.statusCode,
        headers: response.headers,
      ),
      type: error.type,
      error: error.error,
    );
  }

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    final out = <String, dynamic>{};
    query.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) out[key] = value;
    });
    return out;
  }
}

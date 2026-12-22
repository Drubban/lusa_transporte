import 'dart:io';

import 'package:dio/dio.dart';

/// Error de la API ya traducido a un mensaje entendible para el usuario.
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
    this.isNetwork = false,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, List<String>> fieldErrors;

  /// No hubo respuesta del servidor (sin senal, servidor apagado, Tailscale caido).
  final bool isNetwork;

  bool get isUnauthorized => statusCode == 401 && code != 'firma_invalida';
  bool get isSignatureError => code == 'firma_invalida';
  bool get isValidation => statusCode == 422;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  /// Los errores de validacion o permiso no se resuelven reintentando.
  bool get isPermanent => isValidation || isForbidden || isNotFound;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      final offline = error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.error is SocketException;
      return ApiException(
        offline
            ? 'Sin conexion con el servidor. Revisa la senal o que Tailscale este activo.'
            : 'No se pudo completar la solicitud.',
        isNetwork: offline || error.type == DioExceptionType.unknown,
      );
    }

    final status = response.statusCode;
    final data = response.data;
    var message = _defaultMessage(status);
    String? code;
    final errors = <String, List<String>>{};

    if (data is Map) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        message = data['message'] as String;
      }
      code = data['codigo'] as String?;
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          if (value is List) {
            errors[key.toString()] = value.map((e) => e.toString()).toList();
          }
        });
        // El primer error de campo es mas claro que el mensaje general
        if (errors.isNotEmpty) {
          message = errors.values.first.first;
        }
      }
    }

    return ApiException(message, statusCode: status, code: code, fieldErrors: errors);
  }

  static String _defaultMessage(int? status) {
    switch (status) {
      case 401:
        return 'Tu sesion expiro. Inicia sesion de nuevo.';
      case 403:
        return 'No tienes permiso para esta accion.';
      case 404:
        return 'No se encontro el registro.';
      case 422:
        return 'Revisa los datos capturados.';
      case 429:
        return 'Demasiadas solicitudes. Espera un momento.';
      default:
        return 'El servidor no pudo procesar la solicitud (${status ?? 'sin codigo'}).';
    }
  }

  @override
  String toString() => message;
}

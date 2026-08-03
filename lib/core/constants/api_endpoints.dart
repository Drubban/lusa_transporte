class ApiEndpoints {
  // Cambia esta IP por la de tu computadora (usa ipconfig en PowerShell)
  static const String baseUrl = 'http://192.168.88.226:8000/api';

  // Endpoints
  static const String login = '/login';
  static const String registrarMovimiento = '/movimientos';
  static const String guardarMantenimiento = '/documentos-mantenimiento';
  static const String guardarCapacitacion = '/documentos-capacitacion';
  static const String loginDepartamento = '/login/departamento';
  static const String buscarUnidadPorQR = '/unidad/qr/';
  static const String registrarEntrada = '/movimientos/entrada';
  static const String registrarSalida = '/movimientos/salida';
  static const String guardarDocumentoMantenimiento =
      '/documentos-mantenimiento';
  static const String sincronizarMovimientos = '/sync/movimientos';
  static const String asignaciones = '/asignaciones';
}

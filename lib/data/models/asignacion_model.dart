// lib/data/models/asignacion_model.dart
class AsignacionModel {
  final int id;
  final String operadorNombre;
  final String operadorClave;
  final String unidadNumero;
  final String unidadNombre;

  AsignacionModel({
    required this.id,
    required this.operadorNombre,
    required this.operadorClave,
    required this.unidadNumero,
    required this.unidadNombre,
  });

  factory AsignacionModel.fromJson(Map<String, dynamic> json) {
    final operador = json['operador'];
    final unidad = json['unidad'];
    return AsignacionModel(
      id: json['id'],
      operadorNombre: operador['nombre_completo'] ?? 'Sin operador',
      operadorClave: operador['clave_operador'] ?? '',
      unidadNumero: unidad['numero_economico'] ?? 'Sin unidad',
      unidadNombre: unidad['nombre_unidad'] ?? '',
    );
  }

  String get displayText {
    String operador = operadorNombre;
    if (operador.length > 25) {
      operador = '${operador.substring(0, 22)}...';
    }
    return '$operador ($operadorClave) - $unidadNumero';
  }
}

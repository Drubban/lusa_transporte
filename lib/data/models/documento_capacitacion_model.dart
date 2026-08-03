// lib/data/models/documento_capacitacion_model.dart
class DocumentoCapacitacionModel {
  final int? id;
  final int asignacionId;
  final String zona;
  final String fecha;
  final String hora;
  final String firmaOperador;
  final String firmaIng;

  DocumentoCapacitacionModel({
    this.id,
    required this.asignacionId,
    required this.zona,
    required this.fecha,
    required this.hora,
    required this.firmaOperador,
    required this.firmaIng,
  });

  Map<String, dynamic> toJson() => {
    'asignacion_id': asignacionId,
    'zona': zona,
    'fecha': fecha,
    'hora': hora,
    'firma_operador': firmaOperador,
    'firma_ing': firmaIng,
  };
}
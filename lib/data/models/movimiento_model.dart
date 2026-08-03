// lib/data/models/movimiento_model.dart
class MovimientoModel {
  final int? id;
  final String unidadQr;
  final String unidadInfo;
  final String tipo; // 'entrada' o 'salida'
  final DateTime fechaHora;
  final int departamentoId;
  final String? observaciones;

  MovimientoModel({
    this.id,
    required this.unidadQr,
    required this.unidadInfo,
    required this.tipo,
    required this.fechaHora,
    required this.departamentoId,
    this.observaciones,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'unidad_qr': unidadQr,
    'unidad_info': unidadInfo,
    'tipo': tipo,
    'fecha_hora': fechaHora.toIso8601String(),
    'departamento_id': departamentoId,
    'observaciones': observaciones,
  };

  factory MovimientoModel.fromMap(Map<String, dynamic> map) => MovimientoModel(
    id: map['id'],
    unidadQr: map['unidad_qr'],
    unidadInfo: map['unidad_info'],
    tipo: map['tipo'],
    fechaHora: DateTime.parse(map['fecha_hora']),
    departamentoId: map['departamento_id'],
    observaciones: map['observaciones'],
  );
}
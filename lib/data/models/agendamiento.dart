import 'json_utils.dart';
import 'unidad.dart';

class Agendamiento {
  Agendamiento({
    required this.id,
    required this.estado,
    required this.estadoEtiqueta,
    this.fechaAgendada,
    this.diasRestantes,
    this.motivoEtiqueta,
    this.observaciones,
    this.unidad,
  });

  final String id;
  final String estado;
  final String estadoEtiqueta;
  final String? fechaAgendada;
  final int? diasRestantes;
  final String? motivoEtiqueta;
  final String? observaciones;
  final Unidad? unidad;

  factory Agendamiento.fromJson(Map<String, dynamic> json) {
    final unidad = jMap(json['unidad']);
    return Agendamiento(
      id: jStrOr(json['id']),
      estado: jStrOr(json['estado']),
      estadoEtiqueta: jStrOr(json['estado_etiqueta'], jStrOr(json['estado'])),
      fechaAgendada: jStr(json['fecha_agendada']),
      diasRestantes: json['dias_restantes'] == null ? null : jInt(json['dias_restantes']),
      motivoEtiqueta: jStr(json['motivo_etiqueta']),
      observaciones: jStr(json['observaciones']),
      unidad: unidad == null ? null : Unidad.fromJson(unidad),
    );
  }
}

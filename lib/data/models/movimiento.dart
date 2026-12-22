import 'json_utils.dart';
import 'unidad.dart';
import 'usuario.dart';

class Movimiento {
  Movimiento({
    required this.id,
    required this.tipo,
    this.fechaHora,
    this.duracionMinutos,
    this.observaciones,
    this.unidad,
    this.departamento,
    this.registradoPor,
  });

  final String id;
  final String tipo;
  final String? fechaHora;
  final int? duracionMinutos;
  final String? observaciones;
  final Unidad? unidad;
  final Departamento? departamento;
  final String? registradoPor;

  bool get esEntrada => tipo == 'entrada';

  String get duracionTexto {
    final m = duracionMinutos;
    if (m == null) return '';
    if (m < 60) return '$m min';
    return '${m ~/ 60} h ${m % 60} min';
  }

  factory Movimiento.fromJson(Map<String, dynamic> json) {
    final unidad = jMap(json['unidad']);
    final dep = jMap(json['departamento']);
    return Movimiento(
      id: jStrOr(json['id']),
      tipo: jStrOr(json['tipo']),
      fechaHora: jStr(json['fecha_hora']),
      duracionMinutos: json['duracion_minutos'] == null ? null : jInt(json['duracion_minutos']),
      observaciones: jStr(json['observaciones']),
      unidad: unidad == null ? null : Unidad.fromJson(unidad),
      departamento: dep == null ? null : Departamento.fromJson(dep),
      registradoPor: jStr(json['registrado_por']),
    );
  }
}

/// Respuesta de buscar una unidad por su QR.
class QrLookup {
  QrLookup({
    required this.unidad,
    required this.tipoSugerido,
    this.departamento,
    this.estanciaAbierta,
    this.dentroDe,
    this.agendamientoPendiente,
  });

  final Unidad unidad;
  final Departamento? departamento;
  final String tipoSugerido;
  final Movimiento? estanciaAbierta;
  final String? dentroDe;
  final String? agendamientoPendiente;

  factory QrLookup.fromJson(Map<String, dynamic> json) {
    final dep = jMap(json['departamento']);
    final open = jMap(json['estancia_abierta']);
    return QrLookup(
      unidad: Unidad.fromJson(jMap(json['unidad']) ?? const {}),
      departamento: dep == null ? null : Departamento.fromJson(dep),
      tipoSugerido: jStrOr(json['tipo_sugerido'], 'entrada'),
      estanciaAbierta: open == null ? null : Movimiento.fromJson(open),
      dentroDe: jStr(json['dentro_de']),
      agendamientoPendiente: jStr(json['agendamiento_pendiente']),
    );
  }
}

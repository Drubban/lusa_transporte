import 'json_utils.dart';
import 'unidad.dart';

class Revision {
  Revision({
    required this.id,
    required this.disp,
    required this.dispEtiqueta,
    required this.status,
    required this.statusEtiqueta,
    this.fechaReporte,
    this.horaEntrada,
    this.horaSalida,
    this.ruta,
    this.problema,
    this.solucion,
    this.tiempoEstancia,
    this.responsable,
    this.unidad,
  });

  final String id;
  final String disp;
  final String dispEtiqueta;
  final String status;
  final String statusEtiqueta;
  final String? fechaReporte;
  final String? horaEntrada;
  final String? horaSalida;
  final String? ruta;
  final String? problema;
  final String? solucion;
  final double? tiempoEstancia;
  final String? responsable;
  final Unidad? unidad;

  bool get abierta => status == 'pendiente' || status == 'en_proceso';

  factory Revision.fromJson(Map<String, dynamic> json) {
    final unidad = jMap(json['unidad']);
    return Revision(
      id: jStrOr(json['id']),
      disp: jStrOr(json['disp']),
      dispEtiqueta: jStrOr(json['disp_etiqueta'], jStrOr(json['disp'])),
      status: jStrOr(json['status']),
      statusEtiqueta: jStrOr(json['status_etiqueta'], jStrOr(json['status'])),
      fechaReporte: jStr(json['fecha_reporte']),
      horaEntrada: jStr(json['hora_entrada']),
      horaSalida: jStr(json['hora_salida']),
      ruta: jStr(json['ruta']),
      problema: jStr(json['problema']),
      solucion: jStr(json['solucion']),
      tiempoEstancia: jDouble(json['tiempo_estancia']),
      responsable: jStr(json['responsable']),
      unidad: unidad == null ? null : Unidad.fromJson(unidad),
    );
  }
}

import 'json_utils.dart';

/// Indicadores de la pantalla de inicio (GET /resumen).
class Resumen {
  Resumen({
    required this.dentroDepartamento,
    required this.movimientosHoy,
    required this.agendadosHoy,
    required this.agendadosVencidos,
    required this.revisionesAbiertas,
  });

  final int dentroDepartamento;
  final int movimientosHoy;
  final int agendadosHoy;
  final int agendadosVencidos;
  final int revisionesAbiertas;

  factory Resumen.fromJson(Map<String, dynamic> json) => Resumen(
        dentroDepartamento: jInt(json['dentro_departamento']),
        movimientosHoy: jInt(json['movimientos_hoy']),
        agendadosHoy: jInt(json['agendados_hoy']),
        agendadosVencidos: jInt(json['agendados_vencidos']),
        revisionesAbiertas: jInt(json['revisiones_abiertas']),
      );
}

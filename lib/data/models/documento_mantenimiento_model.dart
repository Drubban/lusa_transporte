// lib/data/models/documento_mantenimiento_model.dart
class DocumentoMantenimientoModel {
  final int? id;
  final int asignacionId;
  final String zona;           // reyes, apaxco, citrus
  final List<String> tecnologias;
  final String? pruebaBarras;
  final String? comentarios;
  final String fecha;
  final String hora;
  final int vecesAdeudo;
  final String? observacionesAdeudo;
  final bool vigente;
  final String firmaOperador;
  final String firmaIng;
  final String firmaTabulacion;

  DocumentoMantenimientoModel({
    this.id,
    required this.asignacionId,
    required this.zona,
    required this.tecnologias,
    this.pruebaBarras,
    this.comentarios,
    required this.fecha,
    required this.hora,
    required this.vecesAdeudo,
    this.observacionesAdeudo,
    required this.vigente,
    required this.firmaOperador,
    required this.firmaIng,
    required this.firmaTabulacion,
  });

  Map<String, dynamic> toJson() => {
    'asignacion_id': asignacionId,
    'rol': zona,
    'tecnologia': tecnologias,
    'prueba_barras': pruebaBarras,
    'comentarios': comentarios,
    'fecha': fecha,
    'hora': hora,
    'veces_adeudo': vecesAdeudo,
    'observaciones_adeudo': observacionesAdeudo,
    'vigente': vigente,
    'firma_operador': firmaOperador,
    'firma_ing': firmaIng,
    'firma_tabulacion': firmaTabulacion,
  };
}
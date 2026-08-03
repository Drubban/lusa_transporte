// lib/data/repositories/documento_mantenimiento_repository.dart
import 'package:lusa_transporte/core/storage/database_helper.dart';
import 'package:lusa_transporte/data/models/documento_mantenimiento_model.dart';

class DocumentoMantenimientoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<void> guardarOffline(DocumentoMantenimientoModel doc) async {
    final db = await _dbHelper.database;
    await db.insert('mantenimiento_pendiente', {
      'asignacion_id': doc.asignacionId,
      'zona': doc.zona,
      'tecnologias': doc.tecnologias.join(','),
      'prueba_barras': doc.pruebaBarras,
      'comentarios': doc.comentarios,
      'fecha': doc.fecha,
      'hora': doc.hora,
      'veces_adeudo': doc.vecesAdeudo,
      'observaciones_adeudo': doc.observacionesAdeudo,
      'vigente': doc.vigente ? 1 : 0,
      'firma_operador': doc.firmaOperador,
      'firma_ing': doc.firmaIng,
      'firma_tabulacion': doc.firmaTabulacion,
      'creado_en': DateTime.now().toIso8601String(),
      'intentos': 0,
    });
  }
}
// lib/data/repositories/documento_capacitacion_repository.dart
import 'package:lusa_transporte/core/storage/database_helper.dart';
import 'package:lusa_transporte/data/models/documento_capacitacion_model.dart';

class DocumentoCapacitacionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<void> guardarOffline(DocumentoCapacitacionModel doc) async {
    final db = await _dbHelper.database;
    await db.insert('capacitacion_pendiente', {
      'asignacion_id': doc.asignacionId,
      'zona': doc.zona,
      'fecha': doc.fecha,
      'hora': doc.hora,
      'firma_operador': doc.firmaOperador,
      'firma_ing': doc.firmaIng,
      'creado_en': DateTime.now().toIso8601String(),
      'intentos': 0,
    });
  }
}
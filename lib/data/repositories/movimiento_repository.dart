// lib/data/repositories/movimiento_repository.dart
import 'package:lusa_transporte/core/storage/database_helper.dart';
import 'package:lusa_transporte/data/models/movimiento_model.dart';

class MovimientoRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<void> guardarMovimientoOffline(MovimientoModel movimiento) async {
    final db = await _db.database;
    await db.insert('movimientos_pendientes', {
      ...movimiento.toMap(),
      'creado_en': DateTime.now().toIso8601String(),
      'intentos': 0,
    });
  }

  Future<List<Map<String, dynamic>>> obtenerPendientes() async {
    final db = await _db.database;
    return await db.query('movimientos_pendientes');
  }

  Future<void> eliminarPendiente(int id) async {
    final db = await _db.database;
    await db.delete('movimientos_pendientes', where: 'id = ?', whereArgs: [id]);
  }
}
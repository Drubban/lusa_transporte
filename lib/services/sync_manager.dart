import 'package:lusa_transporte/core/storage/database_helper.dart';
import 'package:lusa_transporte/services/api_service.dart';
import 'package:lusa_transporte/core/utils/network_connectivity.dart';
import 'package:sqflite/sqflite.dart';

class SyncManager {
  final ApiService _api = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Sincroniza todos los datos pendientes (movimientos + documentos)
  Future<void> sincronizarTodo() async {
    final bool hasInternet = await NetworkConnectivity.hasConnection();
    if (!hasInternet) return;

    await _sincronizarMovimientos();
    await _sincronizarMantenimientos();
    await _sincronizarCapacitaciones();
  }

  // ----------------------------------------------------------------------
  // Movimientos de entrada/salida
  // ----------------------------------------------------------------------
  Future<void> _sincronizarMovimientos() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, dynamic>> pendientes = await db.query(
      'movimientos_pendientes',
    );

    for (final item in pendientes) {
      try {
        await _api.registrarMovimiento({
          'unidad_qr': item['unidad_qr'],
          'tipo': item['tipo'],
          'fecha_hora': item['fecha_hora'],
          'departamento_id': item['departamento_id'],
          'observaciones': item['observaciones'] ?? '',
        });

        // Eliminar registro exitoso
        await db.delete(
          'movimientos_pendientes',
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      } catch (e) {
        // Incrementar contador de intentos
        int intentos = (item['intentos'] ?? 0) + 1;
        await db.update(
          'movimientos_pendientes',
          {'intentos': intentos},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
    }
  }

  // ----------------------------------------------------------------------
  // Documentos de mantenimiento (3 firmas)
  // ----------------------------------------------------------------------
  Future<void> _sincronizarMantenimientos() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, dynamic>> pendientes = await db.query(
      'mantenimiento_pendiente',
    );

    for (final item in pendientes) {
      try {
        await _api.guardarMantenimiento({
          'asignacion_id': item['asignacion_id'],
          'rol': item['zona'],
          'tecnologia': (item['tecnologias'] as String).split(','),
          'prueba_barras': item['prueba_barras'],
          'comentarios': item['comentarios'],
          'fecha': item['fecha'],
          'hora': item['hora'],
          'veces_adeudo': item['veces_adeudo'],
          'observaciones_adeudo': item['observaciones_adeudo'],
          'vigente': item['vigente'] == 1,
          'firma_operador': item['firma_operador'],
          'firma_ing': item['firma_ing'],
          'firma_tabulacion': item['firma_tabulacion'],
        });

        await db.delete(
          'mantenimiento_pendiente',
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      } catch (e) {
        int intentos = (item['intentos'] ?? 0) + 1;
        await db.update(
          'mantenimiento_pendiente',
          {'intentos': intentos},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
    }
  }

  // ----------------------------------------------------------------------
  // Documentos de capacitación (2 firmas)
  // ----------------------------------------------------------------------
  Future<void> _sincronizarCapacitaciones() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, dynamic>> pendientes = await db.query(
      'capacitacion_pendiente',
    );

    for (final item in pendientes) {
      try {
        await _api.guardarCapacitacion({
          'asignacion_id': item['asignacion_id'],
          'zona': item['zona'],
          'fecha': item['fecha'],
          'hora': item['hora'],
          'firma_operador': item['firma_operador'],
          'firma_ing': item['firma_ing'],
        });

        await db.delete(
          'capacitacion_pendiente',
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      } catch (e) {
        int intentos = (item['intentos'] ?? 0) + 1;
        await db.update(
          'capacitacion_pendiente',
          {'intentos': intentos},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
    }
  }
}

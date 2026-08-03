// lib/data/repositories/asignacion_repository.dart
import 'package:lusa_transporte/core/storage/database_helper.dart';
import 'package:lusa_transporte/data/models/asignacion_model.dart';
import 'package:lusa_transporte/services/api_service.dart';
import 'package:sqflite/sqflite.dart';

class AsignacionRepository {
  final ApiService _api = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  Future<List<AsignacionModel>> getAsignaciones({
    bool forceRefresh = false,
  }) async {
    final db = await _dbHelper.database;
    if (!forceRefresh && await _hasCache(db)) {
      return await _getFromCache(db);
    }
    try {
      final response = await _api.getAsignaciones();
      final list = (response.data as List)
          .map((j) => AsignacionModel.fromJson(j))
          .toList();
      await _saveCache(db, list);
      return list;
    } catch (e) {
      return await _getFromCache(db);
    }
  }

  Future<bool> _hasCache(Database db) async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM cache_asignaciones'),
    );
    return count! > 0;
  }

  Future<List<AsignacionModel>> _getFromCache(Database db) async {
    final maps = await db.query('cache_asignaciones');
    return maps
        .map(
          (m) => AsignacionModel(
            id: m['id'] as int, // asegura tipo int
            operadorNombre: m['operador_nombre'] as String? ?? '',
            operadorClave: m['operador_clave'] as String? ?? '',
            unidadNumero: m['unidad_numero'] as String? ?? '',
            unidadNombre: m['unidad_nombre'] as String? ?? '',
          ),
        )
        .toList();
  }

  Future<void> _saveCache(Database db, List<AsignacionModel> list) async {
    await db.delete('cache_asignaciones');
    for (var a in list) {
      await db.insert('cache_asignaciones', {
        'id': a.id,
        'operador_nombre': a.operadorNombre,
        'operador_clave': a.operadorClave,
        'unidad_numero': a.unidadNumero,
        'unidad_nombre': a.unidadNombre,
      });
    }
  }
}

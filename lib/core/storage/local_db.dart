import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Operacion guardada sin conexion que se enviara despues.
class PendingOperation {
  PendingOperation({
    required this.id,
    required this.kind,
    required this.uuid,
    required this.endpoint,
    required this.payload,
    required this.label,
    required this.createdAt,
    required this.attempts,
    this.lastError,
    this.rejected = false,
  });

  final int id;
  final String kind;
  final String uuid;
  final String endpoint;
  final Map<String, dynamic> payload;
  final String label;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  /// El servidor la rechazo (datos invalidos): requiere atencion del usuario.
  final bool rejected;

  factory PendingOperation.fromRow(Map<String, Object?> row) => PendingOperation(
        id: row['id'] as int,
        kind: row['kind'] as String,
        uuid: row['uuid'] as String,
        endpoint: row['endpoint'] as String,
        payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
        label: row['label'] as String? ?? '',
        createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
        attempts: row['attempts'] as int? ?? 0,
        lastError: row['last_error'] as String?,
        rejected: (row['rejected'] as int? ?? 0) == 1,
      );
}

/// Base local: cola de operaciones offline y cache de catalogos.
class LocalDb {
  Database? _db;

  Future<Database> get _database async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'lusa_sistemas.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pending_ops (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            uuid TEXT NOT NULL UNIQUE,
            endpoint TEXT NOT NULL,
            payload TEXT NOT NULL,
            label TEXT,
            created_at TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            rejected INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE cache (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
    _db = db;
    return db;
  }

  Future<void> enqueue({
    required String kind,
    required String uuid,
    required String endpoint,
    required Map<String, dynamic> payload,
    required String label,
  }) async {
    final db = await _database;
    await db.insert(
      'pending_ops',
      {
        'kind': kind,
        'uuid': uuid,
        'endpoint': endpoint,
        'payload': jsonEncode(payload),
        'label': label,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<PendingOperation>> pending({String? kind, bool includeRejected = true}) async {
    final db = await _database;
    final where = <String>[];
    final args = <Object?>[];
    if (kind != null) {
      where.add('kind = ?');
      args.add(kind);
    }
    if (!includeRejected) {
      where.add('rejected = 0');
    }
    final rows = await db.query(
      'pending_ops',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id ASC',
    );
    return rows.map(PendingOperation.fromRow).toList();
  }

  Future<void> remove(int id) async {
    final db = await _database;
    await db.delete('pending_ops', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markFailed(int id, String error, {bool rejected = false}) async {
    final db = await _database;
    await db.rawUpdate(
      'UPDATE pending_ops SET attempts = attempts + 1, last_error = ?, rejected = ? WHERE id = ?',
      [error, rejected ? 1 : 0, id],
    );
  }

  Future<void> retry(int id) async {
    final db = await _database;
    await db.update('pending_ops', {'rejected': 0, 'last_error': null}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> putCache(String key, Object value) async {
    final db = await _database;
    await db.insert(
      'cache',
      {'key': key, 'value': jsonEncode(value), 'updated_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<dynamic> getCache(String key) async {
    final db = await _database;
    final rows = await db.query('cache', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value'] as String);
  }

  Future<void> clearCache() async {
    final db = await _database;
    await db.delete('cache');
  }
}

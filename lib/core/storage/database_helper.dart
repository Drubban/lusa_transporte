import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, 'lusa_offline.db');
    return await openDatabase(
      path,
      version: 2, // Aumenta la versión para forzar la recreación si es necesario
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabla para movimientos offline
    await db.execute('''
      CREATE TABLE IF NOT EXISTS movimientos_pendientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        unidad_qr TEXT,
        unidad_info TEXT,
        tipo TEXT,
        fecha_hora TEXT,
        departamento_id INTEGER,
        observaciones TEXT,
        intentos INTEGER DEFAULT 0,
        creado_en TEXT
      )
    ''');

    // Tabla para documentos de mantenimiento offline
    await db.execute('''
      CREATE TABLE IF NOT EXISTS mantenimiento_pendiente (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        asignacion_id INTEGER,
        zona TEXT,
        tecnologias TEXT,
        prueba_barras TEXT,
        comentarios TEXT,
        fecha TEXT,
        hora TEXT,
        veces_adeudo INTEGER,
        observaciones_adeudo TEXT,
        vigente INTEGER,
        firma_operador TEXT,
        firma_ing TEXT,
        firma_tabulacion TEXT,
        intentos INTEGER DEFAULT 0,
        creado_en TEXT
      )
    ''');

    // Tabla para documentos de capacitación offline
    await db.execute('''
      CREATE TABLE IF NOT EXISTS capacitacion_pendiente (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        asignacion_id INTEGER,
        zona TEXT,
        fecha TEXT,
        hora TEXT,
        firma_operador TEXT,
        firma_ing TEXT,
        intentos INTEGER DEFAULT 0,
        creado_en TEXT
      )
    ''');

    // Tabla caché para asignaciones (operador + unidad)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cache_asignaciones (
        id INTEGER PRIMARY KEY,
        operador_nombre TEXT,
        operador_clave TEXT,
        unidad_numero TEXT,
        unidad_nombre TEXT
      )
    ''');
  }
}
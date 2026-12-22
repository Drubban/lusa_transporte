import 'package:uuid/uuid.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/local_db.dart';
import '../../services/sync_service.dart';
import '../models/agendamiento.dart';
import '../models/inventario_item.dart';
import '../models/json_utils.dart';
import '../models/movimiento.dart';
import '../models/persona.dart';
import '../models/resumen.dart';
import '../models/revision.dart';
import '../models/rondin.dart';
import '../models/unidad.dart';
import '../models/usuario.dart';

const _uuid = Uuid();

/// Resultado de guardar algo que puede quedar en cola sin conexion.
class SaveResult<T> {
  SaveResult.sent(this.value) : queued = false;
  SaveResult.queued() : value = null, queued = true;

  final T? value;

  /// Se guardo en el celular y se enviara al recuperar la conexion.
  final bool queued;
}

/// Pagina de una coleccion paginada de Laravel.
class PageResult<T> {
  PageResult(this.items, {required this.currentPage, required this.lastPage});

  final List<T> items;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;

  static PageResult<E> parse<E>(dynamic body, E Function(Map<String, dynamic>) map) {
    final meta = body is Map ? jMap(body['meta']) : null;
    return PageResult<E>(
      jData(body).map(map).toList(),
      currentPage: jInt(meta?['current_page'], 1),
      lastPage: jInt(meta?['last_page'], 1),
    );
  }
}

/// Catalogos (unidades, departamentos) con cache local para usarlos sin senal.
class CatalogRepository {
  CatalogRepository(this._api, this._db);

  final ApiClient _api;
  final LocalDb _db;

  Future<Resumen> resumen() async => Resumen.fromJson(jMap(await _api.get('/resumen')) ?? const {});

  /// Unidades activas. Si no hay conexion se usa la ultima lista descargada.
  Future<List<Unidad>> unidades({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.getCache('unidades');
      if (cached != null) {
        _refreshUnitsQuietly();
        return jList(cached).map(Unidad.fromJson).toList();
      }
    }
    try {
      final data = jData(await _api.get('/unidades', query: {'limite': 1000}));
      await _db.putCache('unidades', data);
      return data.map(Unidad.fromJson).toList();
    } on ApiException catch (e) {
      final cached = await _db.getCache('unidades');
      if (e.isNetwork && cached != null) return jList(cached).map(Unidad.fromJson).toList();
      rethrow;
    }
  }

  void _refreshUnitsQuietly() {
    _api.get('/unidades', query: {'limite': 1000}).then((body) => _db.putCache('unidades', jData(body))).catchError((_) {});
  }

  Future<List<Departamento>> departamentos() async {
    try {
      final data = jData(await _api.get('/departamentos'));
      await _db.putCache('departamentos', data);
      return data.map(Departamento.fromJson).toList();
    } on ApiException catch (e) {
      final cached = await _db.getCache('departamentos');
      if (e.isNetwork && cached != null) return jList(cached).map(Departamento.fromJson).toList();
      rethrow;
    }
  }

  /// Operadores activos. Sin conexion se usa la ultima lista descargada.
  Future<List<Operador>> operadores({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final cached = await _db.getCache('operadores');
      if (cached != null) {
        _api.get('/operadores').then((body) => _db.putCache('operadores', jData(body))).catchError((_) {});
        return jList(cached).map(Operador.fromJson).toList();
      }
    }
    try {
      final data = jData(await _api.get('/operadores'));
      await _db.putCache('operadores', data);
      return data.map(Operador.fromJson).toList();
    } on ApiException catch (e) {
      final cached = await _db.getCache('operadores');
      if (e.isNetwork && cached != null) return jList(cached).map(Operador.fromJson).toList();
      rethrow;
    }
  }

  /// Cuantos ajustes y revisiones de adeudo tiene el operador.
  Future<HistorialOperador> historialOperador(String operadorId) async =>
      HistorialOperador.fromJson(jMap(await _api.get('/operadores/$operadorId/historial')) ?? const {});

  /// Estado de la unidad por su QR (token) o, si la camara falla, por la unidad elegida de la lista.
  Future<QrLookup> porQr(String? token, {String? departamentoId, String? unidadId}) async {
    final body = await _api.post('/unidades/qr', body: {
      if (token != null) 'token': token,
      if (unidadId != null) 'unidad_id': unidadId,
      if (departamentoId != null) 'departamento_id': departamentoId,
    });
    return QrLookup.fromJson(jMap(body) ?? const {});
  }

  /// Tecnologias y firmas que usan los documentos.
  Future<Map<String, dynamic>> catalogosDocumento() async {
    try {
      final body = jMap(await _api.get('/catalogos/documentos')) ?? const {};
      await _db.putCache('catalogos_documento', body);
      return body;
    } on ApiException catch (e) {
      final cached = await _db.getCache('catalogos_documento');
      if (e.isNetwork && cached is Map) return Map<String, dynamic>.from(cached);
      rethrow;
    }
  }
}

class MovimientoRepository {
  MovimientoRepository(this._api, this._sync);

  final ApiClient _api;
  final SyncService _sync;

  Future<PageResult<Movimiento>> historial({int page = 1, String? fecha}) async =>
      PageResult.parse(await _api.get('/movimientos', query: {'page': page, 'fecha': fecha}), Movimiento.fromJson);

  Future<List<Movimiento>> dentro() async => jData(await _api.get('/movimientos/dentro')).map(Movimiento.fromJson).toList();

  /// Registra entrada o salida. Sin conexion se guarda para enviarlo despues.
  Future<SaveResult<Movimiento>> registrar({
    String? tokenQr,
    String? unidadId,
    String? departamentoId,
    String? tipo,
    String? observaciones,
    required String label,
  }) async {
    final payload = <String, dynamic>{
      'uuid': _uuid.v4(),
      if (tokenQr != null) 'token_qr': tokenQr,
      if (unidadId != null) 'unidad_id': unidadId,
      if (departamentoId != null) 'departamento_id': departamentoId,
      if (tipo != null) 'tipo': tipo,
      'fecha_hora': DateTime.now().toIso8601String(),
      if (observaciones != null && observaciones.trim().isNotEmpty) 'observaciones': observaciones.trim(),
    };
    try {
      final body = await _api.post('/movimientos', body: payload);
      return SaveResult.sent(Movimiento.fromJson(jMap(jMap(body)?['data']) ?? const {}));
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _sync.enqueue(kind: 'movimiento', uuid: payload['uuid'] as String, endpoint: '/movimientos', payload: payload, label: label);
      return SaveResult.queued();
    }
  }
}

class RondinRepository {
  RondinRepository(this._api, this._sync);

  final ApiClient _api;
  final SyncService _sync;

  static String newUuid() => _uuid.v4();

  /// Registros del dia y su resumen.
  Future<(List<Rondin>, RondinResumen)> delDia(String fecha) async {
    final body = await _api.get('/rondines', query: {'fecha': fecha});
    final summary = jMap(body is Map ? body['resumen'] : null);
    return (
      jData(body).map(Rondin.fromJson).toList(),
      summary == null ? RondinResumen.empty(fecha) : RondinResumen.fromJson(summary),
    );
  }

  /// Rondines guardados en el celular que aun no se envian.
  Future<List<Rondin>> pendientes(String fecha) async {
    final ops = await _sync.operations(kind: 'rondin');
    return ops
        .where((op) => (op.payload['fecha'] ?? '') == fecha)
        .map((op) => Rondin.fromPending(op.payload, op.label))
        .toList();
  }

  Future<SaveResult<Rondin>> guardar(Map<String, dynamic> payload, {required String label}) async {
    try {
      final body = await _api.post('/rondines', body: payload);
      return SaveResult.sent(Rondin.fromJson(jMap(jMap(body)?['data']) ?? const {}));
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _sync.enqueue(kind: 'rondin', uuid: payload['uuid'] as String, endpoint: '/rondines', payload: payload, label: label);
      return SaveResult.queued();
    }
  }

  Future<List<int>> pdf(String fecha, {bool fotos = true}) =>
      _api.getBytes('/rondines/pdf', query: {'fecha': fecha, 'fotos': fotos ? 1 : 0});
}

class RevisionRepository {
  RevisionRepository(this._api);

  final ApiClient _api;

  Future<PageResult<Revision>> listar({String? status, String? search, int page = 1}) async => PageResult.parse(
        await _api.get('/revisiones', query: {'status': status, 'search': search, 'page': page}),
        Revision.fromJson,
      );

  /// dispositivos y estados vigentes en el servidor.
  Future<(Map<String, String>, Map<String, String>)> catalogos() async {
    final body = jMap(await _api.get('/revisiones/catalogos')) ?? const {};
    return (jOptions(body['dispositivos']), jOptions(body['estados']));
  }

  Future<Revision> crear(Map<String, dynamic> data) async =>
      Revision.fromJson(jMap(jMap(await _api.post('/revisiones', body: data))?['data']) ?? const {});

  Future<Revision> actualizar(String id, {required String status, String? solucion, String? horaSalida}) async {
    final body = await _api.patch('/revisiones/$id', body: {
      'status': status,
      'solucion': solucion,
      'hora_salida': horaSalida,
    });
    return Revision.fromJson(jMap(jMap(body)?['data']) ?? const {});
  }
}

class AgendamientoRepository {
  AgendamientoRepository(this._api);

  final ApiClient _api;

  Future<List<Agendamiento>> listar(String vista) async =>
      jData(await _api.get('/agendamientos', query: {'vista': vista})).map(Agendamiento.fromJson).toList();

  Future<Map<String, String>> motivos() async => jOptions(await _api.get('/agendamientos/motivos'));

  Future<void> cumplir(String id) => _api.post('/agendamientos/$id/cumplir');

  Future<void> noPresentado(String id, {required String motivo, String? fechaReprogramada, String? observaciones}) =>
      _api.post('/agendamientos/$id/no-presentado', body: {
        'motivo': motivo,
        'fecha_reprogramada': fechaReprogramada,
        'observaciones': observaciones,
      });
}

class InventarioRepository {
  InventarioRepository(this._api);

  final ApiClient _api;

  Future<(PageResult<InventarioItem>, Map<String, String>)> listar({String? search, String? categoria, int page = 1}) async {
    final body = await _api.get('/inventario', query: {'search': search, 'categoria': categoria, 'page': page});
    return (
      PageResult.parse(body, InventarioItem.fromJson),
      jOptions(body is Map ? body['categorias'] : null),
    );
  }
}

class DocumentoRepository {
  DocumentoRepository(this._api, this._sync);

  final ApiClient _api;
  final SyncService _sync;

  /// tipo: mantenimiento | capacitacion. Devuelve el folio o null si quedo en cola.
  Future<SaveResult<String>> guardar(String tipo, Map<String, dynamic> payload, {required String label}) async {
    payload['uuid'] ??= _uuid.v4();
    final endpoint = '/documentos/$tipo';
    try {
      final body = jMap(await _api.post(endpoint, body: payload));
      return SaveResult.sent(jStrOr(body?['folio']));
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      await _sync.enqueue(kind: 'documento_$tipo', uuid: payload['uuid'] as String, endpoint: endpoint, payload: payload, label: label);
      return SaveResult.queued();
    }
  }
}

/// Acceso unico a los repositorios desde las pantallas.
class Repositories {
  Repositories({required ApiClient api, required LocalDb db, required SyncService sync})
      : catalog = CatalogRepository(api, db),
        movimientos = MovimientoRepository(api, sync),
        rondines = RondinRepository(api, sync),
        revisiones = RevisionRepository(api),
        agendamientos = AgendamientoRepository(api),
        inventario = InventarioRepository(api),
        documentos = DocumentoRepository(api, sync);

  final CatalogRepository catalog;
  final MovimientoRepository movimientos;
  final RondinRepository rondines;
  final RevisionRepository revisiones;
  final AgendamientoRepository agendamientos;
  final InventarioRepository inventario;
  final DocumentoRepository documentos;
}

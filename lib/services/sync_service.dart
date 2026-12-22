import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/local_db.dart';

/// Envia al servidor lo que se guardo sin conexion (movimientos, rondines y
/// documentos). Cada operacion lleva un uuid, asi que reenviarla no duplica.
class SyncService extends ChangeNotifier {
  SyncService({required this.api, required this.db}) {
    _connectivity = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        syncNow();
      }
    });
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => syncNow());
  }

  final ApiClient api;
  final LocalDb db;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  Timer? _timer;

  int _pending = 0;
  int _rejected = 0;
  bool _running = false;
  String? _lastError;

  int get pendingCount => _pending;
  int get rejectedCount => _rejected;
  bool get isSyncing => _running;
  String? get lastError => _lastError;

  Future<void> refreshCounts() async {
    final all = await db.pending();
    _pending = all.where((op) => !op.rejected).length;
    _rejected = all.where((op) => op.rejected).length;
    notifyListeners();
  }

  Future<void> enqueue({
    required String kind,
    required String uuid,
    required String endpoint,
    required Map<String, dynamic> payload,
    required String label,
  }) async {
    await db.enqueue(kind: kind, uuid: uuid, endpoint: endpoint, payload: payload, label: label);
    await refreshCounts();
  }

  /// Devuelve cuantas operaciones se enviaron.
  Future<int> syncNow() async {
    if (_running) return 0;
    _running = true;
    _lastError = null;
    notifyListeners();
    var sent = 0;
    try {
      final operations = await db.pending(includeRejected: false);
      for (final op in operations) {
        try {
          await api.post(op.endpoint, body: op.payload);
          await db.remove(op.id);
          sent++;
        } on ApiException catch (e) {
          if (e.isNetwork || e.isUnauthorized || e.isSignatureError) {
            // Se reintenta despues; no tiene caso seguir con las demas
            _lastError = e.message;
            break;
          }
          await db.markFailed(op.id, e.message, rejected: e.isPermanent);
        }
      }
    } finally {
      _running = false;
      await refreshCounts();
    }
    return sent;
  }

  Future<List<PendingOperation>> operations({String? kind}) => db.pending(kind: kind);

  Future<void> retry(PendingOperation op) async {
    await db.retry(op.id);
    await syncNow();
  }

  Future<void> discard(PendingOperation op) async {
    await db.remove(op.id);
    await refreshCounts();
  }

  @override
  void dispose() {
    _connectivity?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}

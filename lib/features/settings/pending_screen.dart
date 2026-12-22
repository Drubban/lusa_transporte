import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/storage/local_db.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../services/sync_service.dart';

/// Registros guardados sin conexion: permite reenviarlos o descartarlos.
class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key});

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  List<PendingOperation> _ops = const [];

  static const _kinds = {
    'rondin': 'Rondín',
    'movimiento': 'Entrada / salida',
    'documento_mantenimiento': 'Documento de mantenimiento',
    'documento_capacitacion': 'Capacitacion',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ops = await context.read<SyncService>().operations();
    if (mounted) setState(() => _ops = ops);
  }

  Future<void> _syncAll() async {
    final sync = context.read<SyncService>();
    final sent = await sync.syncNow();
    if (!mounted) return;
    Toast.show(context, 'Enviados: $sent. ${sync.lastError ?? ''}');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final syncing = context.watch<SyncService>().isSyncing;
    return Scaffold(
      appBar: AppBar(title: const Text('Registros sin enviar')),
      floatingActionButton: _ops.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: syncing ? null : _syncAll,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(syncing ? 'Enviando...' : 'Enviar ahora'),
            ),
      body: _ops.isEmpty
          ? const EmptyState(icon: Icons.cloud_done_outlined, text: 'Todo esta enviado al servidor.')
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _ops.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final op = _ops[index];
                return SectionCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text('${_kinds[op.kind] ?? op.kind} · ${op.label}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text(Fmt.dateTime(op.createdAt), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ]),
                    if (op.lastError != null) ...[
                      const SizedBox(height: 6),
                      Text(op.lastError!, style: TextStyle(color: op.rejected ? AppColors.red : AppColors.gold700)),
                    ],
                    if (op.rejected)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(
                          onPressed: () async {
                            await context.read<SyncService>().discard(op);
                            await _load();
                          },
                          child: const Text('Descartar'),
                        ),
                        TextButton(
                          onPressed: () async {
                            await context.read<SyncService>().retry(op);
                            await _load();
                          },
                          child: const Text('Reintentar'),
                        ),
                      ]),
                  ]),
                );
              },
            ),
    );
  }
}

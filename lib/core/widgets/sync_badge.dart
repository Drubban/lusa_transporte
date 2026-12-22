import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/sync_service.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// Indicador en la barra superior de registros guardados sin conexion.
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncService>();
    final pending = sync.pendingCount + sync.rejectedCount;
    if (pending == 0 && !sync.isSyncing) return const SizedBox.shrink();

    return IconButton(
      tooltip: 'Pendientes de enviar',
      onPressed: sync.isSyncing
          ? null
          : () async {
              final sent = await sync.syncNow();
              if (!context.mounted) return;
              final left = sync.pendingCount;
              Toast.show(
                context,
                left == 0
                    ? 'Todo enviado ($sent).'
                    : 'Enviados: $sent. Quedan $left pendientes. ${sync.lastError ?? ''}',
                error: left > 0,
              );
            },
      icon: sync.isSyncing
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Badge(
              label: Text('$pending'),
              backgroundColor: sync.rejectedCount > 0 ? AppColors.red : AppColors.gold,
              textColor: sync.rejectedCount > 0 ? Colors.white : AppColors.ink,
              child: const Icon(Icons.cloud_upload_outlined),
            ),
    );
  }
}

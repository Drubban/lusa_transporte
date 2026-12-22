import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/movimiento.dart';
import '../../data/repositories/repositories.dart';

/// Unidades dentro del departamento y movimientos recientes.
class HistorialScreen extends StatelessWidget {
  const HistorialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historial'),
          bottom: const TabBar(tabs: [Tab(text: 'Dentro ahora'), Tab(text: 'Movimientos')]),
        ),
        body: const TabBarView(children: [_InsideTab(), _HistoryTab()]),
      ),
    );
  }
}

class _InsideTab extends StatefulWidget {
  const _InsideTab();

  @override
  State<_InsideTab> createState() => _InsideTabState();
}

class _InsideTabState extends State<_InsideTab> {
  late Future<List<Movimiento>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repositories>().movimientos.dentro();
  }

  Future<void> _reload() async {
    setState(() => _future = context.read<Repositories>().movimientos.dentro());
    await _future.catchError((_) => <Movimiento>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Movimiento>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) {
          final e = snapshot.error;
          return ErrorRetry(message: e is ApiException ? e.message : 'No se pudo cargar.', onRetry: _reload);
        }
        final items = snapshot.data ?? const [];
        if (items.isEmpty) return const EmptyState(icon: Icons.garage_outlined, text: 'No hay unidades dentro del departamento.');
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _MovementTile(items[i], showDuration: false),
          ),
        );
      },
    );
  }
}

class _HistoryTab extends StatefulWidget {
  const _HistoryTab();

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  final List<Movimiento> _items = [];
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _page = 1;
      _hasMore = true;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<Repositories>().movimientos.historial(page: _page);
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _hasMore = result.hasMore;
        _page++;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _error != null) return ErrorRetry(message: _error!, onRetry: _refresh);
    if (_items.isEmpty && _loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) return const EmptyState(icon: Icons.history, text: 'Sin movimientos registrados.');
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          if (i >= _items.length) {
            // Se pide la siguiente pagina despues de dibujar (no se puede llamar setState en build)
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
            return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
          }
          return _MovementTile(_items[i]);
        },
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile(this.movement, {this.showDuration = true});

  final Movimiento movement;
  final bool showDuration;

  @override
  Widget build(BuildContext context) {
    final entry = movement.esEntrada;
    return SectionCard(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Icon(entry ? Icons.login : Icons.logout, color: entry ? AppColors.green : AppColors.blue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(movement.unidad?.etiqueta ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
              [movement.departamento?.nombre, Fmt.fromApiDateTime(movement.fechaHora), movement.registradoPor]
                  .where((e) => e != null && e.isNotEmpty)
                  .join(' · '),
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ]),
        ),
        if (showDuration && movement.duracionTexto.isNotEmpty) StatusBadge(movement.duracionTexto, color: AppColors.ink2),
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/inventario_item.dart';
import '../../data/repositories/repositories.dart';

/// Consulta del inventario de sistemas (solo lectura).
class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  final _search = TextEditingController();
  final List<InventarioItem> _items = [];
  Map<String, String> _categories = const {};
  String? _category;
  int _page = 1;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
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
      final (page, categories) = await context.read<Repositories>().inventario.listar(
            search: _search.text.trim(),
            categoria: _category,
            page: _page,
          );
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _hasMore = page.hasMore;
        _page++;
        if (categories.isNotEmpty) _categories = categories;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _detail(InventarioItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, controller) => ListView(controller: controller, padding: const EdgeInsets.all(20), children: [
          Text(item.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final row in item.detalle) DetailRow(row.key, row.value),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inventario')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _reload(),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Articulo, serie, IMEI o persona'),
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: _category == null,
                  onSelected: (_) {
                    setState(() => _category = null);
                    _reload();
                  },
                ),
              ),
              for (final e in _categories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: _category == e.key,
                    onSelected: (_) {
                      setState(() => _category = e.key);
                      _reload();
                    },
                  ),
                ),
            ]),
          ),
        Expanded(
          child: _items.isEmpty && _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty && _error != null
                  ? ErrorRetry(message: _error!, onRetry: _reload)
                  : _items.isEmpty
                      ? const EmptyState(icon: Icons.inventory_2_outlined, text: 'Sin resultados.')
                      : RefreshIndicator(
                          onRefresh: _reload,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _items.length + (_hasMore ? 1 : 0),
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              if (i >= _items.length) {
                                WidgetsBinding.instance.addPostFrameCallback((_) => _loadMore());
                                return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                              }
                              final item = _items[i];
                              return SectionCard(
                                onTap: () => _detail(item),
                                child: Row(children: [
                                  Expanded(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text('${item.folio != null ? '${item.folio} ' : ''}${item.nombre}',
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                      Text(
                                        [item.categoria, item.estado == 'Activo' ? null : item.estado, item.marcaModelo, item.responsable, item.sede]
                                            .where((e) => e != null && e.isNotEmpty)
                                            .join(' · '),
                                        style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                                      ),
                                    ]),
                                  ),
                                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                    Text('${item.cantidad}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                    if (item.stock > 0) StatusBadge('${item.stock} en stock', color: AppColors.green),
                                  ]),
                                ]),
                              );
                            },
                          ),
                        ),
        ),
      ]),
    );
  }
}

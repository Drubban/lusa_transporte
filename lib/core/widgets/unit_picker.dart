import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/unidad.dart';
import '../../data/repositories/repositories.dart';
import '../../features/scanner/scanner_screen.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// Unidad elegida por QR o por busqueda. Sin conexion puede quedar solo el token.
class UnitSelection {
  UnitSelection({this.unidad, this.tokenQr});

  final Unidad? unidad;
  final String? tokenQr;

  String get label => unidad?.etiqueta ?? 'Unidad por QR (se valida al enviar)';
  String? get unidadId => unidad?.id;
}

/// Abre la lista de unidades para elegir una (alternativa cuando no se puede escanear).
Future<Unidad?> pickUnitFromList(BuildContext context) => showModalBottomSheet<Unidad>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _UnitSearchSheet(),
    );

/// Campo para elegir la unidad: escanear su QR o buscarla en la lista.
class UnitPicker extends StatelessWidget {
  const UnitPicker({super.key, required this.value, required this.onChanged, this.errorText, this.warning});

  final UnitSelection? value;
  final ValueChanged<UnitSelection?> onChanged;
  final String? errorText;
  final String? warning;

  Future<void> _scan(BuildContext context) async {
    final token = await ScannerScreen.scan(context);
    if (token == null || !context.mounted) return;
    final repos = context.read<Repositories>();
    try {
      final lookup = await repos.catalog.porQr(token);
      onChanged(UnitSelection(unidad: lookup.unidad, tokenQr: token));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.isNetwork) {
        // Sin senal se guarda el token; el servidor identifica la unidad al sincronizar
        onChanged(UnitSelection(tokenQr: token));
        Toast.show(context, 'Sin conexion: la unidad se identificara al enviar.');
      } else {
        Toast.error(context, e);
      }
    }
  }

  Future<void> _search(BuildContext context) async {
    final selected = await pickUnitFromList(context);
    if (selected != null) onChanged(UnitSelection(unidad: selected));
  }

  @override
  Widget build(BuildContext context) {
    final unit = value?.unidad;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.directions_bus_filled_outlined, color: AppColors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: value == null
                ? const Text('Elige la unidad', style: TextStyle(color: AppColors.muted, fontSize: 15))
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(unit?.numeroEconomico ?? 'Unidad por QR',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(
                      unit == null
                          ? 'Se validara al enviar'
                          : [unit.nombre, unit.zonaVisible].where((e) => e != null && e.isNotEmpty).join(' · '),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ]),
          ),
          if (value != null)
            IconButton(tooltip: 'Quitar', onPressed: () => onChanged(null), icon: const Icon(Icons.close)),
        ]),
      ),
      if (errorText != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(errorText!, style: const TextStyle(color: AppColors.red, fontSize: 12.5)),
        ),
      if (warning != null)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppColors.gold50, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.info_outline, color: AppColors.gold700, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(warning!, style: const TextStyle(color: AppColors.gold700, fontSize: 13))),
          ]),
        ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () => _scan(context),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Escanear QR'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _search(context),
            icon: const Icon(Icons.search),
            label: const Text('Buscar'),
          ),
        ),
      ]),
    ]);
  }
}

class _UnitSearchSheet extends StatefulWidget {
  const _UnitSearchSheet();

  @override
  State<_UnitSearchSheet> createState() => _UnitSearchSheetState();
}

class _UnitSearchSheetState extends State<_UnitSearchSheet> {
  List<Unidad> _all = const [];
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final units = await context.read<Repositories>().catalog.unidades(forceRefresh: force);
      if (!mounted) return;
      setState(() => _all = units);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is ApiException ? e.message : 'No se pudo cargar la lista de unidades.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _all.where((u) => u.matches(_query)).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  autofocus: true,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Numero, apodo u operador'),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              IconButton(tooltip: 'Actualizar lista', onPressed: () => _load(force: true), icon: const Icon(Icons.refresh)),
            ]),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErrorRetry(message: _error!, onRetry: () => _load(force: true))
                    : results.isEmpty
                        ? const EmptyState(icon: Icons.search_off, text: 'Sin coincidencias.')
                        : ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, index) {
                              final unit = results[index];
                              return ListTile(
                                title: Text(unit.numeroEconomico, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text([unit.nombre, unit.zonaVisible, unit.operador?.nombre]
                                    .where((e) => e != null && e.isNotEmpty)
                                    .join(' · ')),
                                onTap: () => Navigator.of(context).pop(unit),
                              );
                            },
                          ),
          ),
        ]),
      ),
    );
  }
}

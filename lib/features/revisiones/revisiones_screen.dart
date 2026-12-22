import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/revision.dart';
import '../../data/repositories/repositories.dart';
import 'revision_form_screen.dart';

/// Revisiones de optocontrol: abiertas por defecto, con cambio rapido de estado.
class RevisionesScreen extends StatefulWidget {
  const RevisionesScreen({super.key});

  @override
  State<RevisionesScreen> createState() => _RevisionesScreenState();
}

class _RevisionesScreenState extends State<RevisionesScreen> {
  Map<String, String> _devices = const {};
  Map<String, String> _states = const {};
  String? _status;
  final _search = TextEditingController();
  List<Revision> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final (devices, states) = await context.read<Repositories>().revisiones.catalogos();
      if (mounted) setState(() {
        _devices = devices;
        _states = states;
      });
    } catch (_) {}
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.read<Repositories>().revisiones.listar(status: _status, search: _search.text.trim());
      if (mounted) setState(() => _items = page.items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pendiente':
        return AppColors.gold700;
      case 'en_proceso':
        return AppColors.sky;
      case 'resuelto':
        return AppColors.green;
      case 'cancelado':
        return AppColors.red;
      default:
        return AppColors.muted;
    }
  }

  Future<void> _update(Revision revision) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _UpdateSheet(revision: revision, states: _states),
    );
    if (changed == true) await _load();
  }

  Future<void> _create() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RevisionFormScreen(devices: _devices, states: _states)),
    );
    if (created == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revisiones optocontrol')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _devices.isEmpty ? null : _create,
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Unidad, problema o ruta'),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: const Text('Abiertas'),
                selected: _status == null,
                onSelected: (_) {
                  setState(() => _status = null);
                  _load();
                },
              ),
            ),
            for (final entry in _states.entries)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(entry.value),
                  selected: _status == entry.key,
                  onSelected: (_) {
                    setState(() => _status = entry.key);
                    _load();
                  },
                ),
              ),
          ]),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? ErrorRetry(message: _error!, onRetry: _load)
                  : _items.isEmpty
                      ? const EmptyState(icon: Icons.task_alt, text: 'No hay revisiones con este filtro.')
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final r = _items[i];
                              return SectionCard(
                                onTap: () => _update(r),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Text(r.unidad?.numeroEconomico ?? '-', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                    const SizedBox(width: 8),
                                    StatusBadge(r.dispEtiqueta, color: AppColors.blue),
                                    const Spacer(),
                                    StatusBadge(r.statusEtiqueta, color: _statusColor(r.status)),
                                  ]),
                                  const SizedBox(height: 6),
                                  Text(r.problema ?? '-', maxLines: 3, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text(
                                    [Fmt.fromApiDate(r.fechaReporte), r.horaEntrada, r.ruta].where((e) => e != null && e.isNotEmpty).join(' · '),
                                    style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                                  ),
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

class _UpdateSheet extends StatefulWidget {
  const _UpdateSheet({required this.revision, required this.states});

  final Revision revision;
  final Map<String, String> states;

  @override
  State<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<_UpdateSheet> {
  late String _status = widget.revision.status;
  late final TextEditingController _solution = TextEditingController(text: widget.revision.solucion ?? '');
  TimeOfDay? _exit;
  bool _saving = false;

  @override
  void dispose() {
    _solution.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final exit = _exit;
      await context.read<Repositories>().revisiones.actualizar(
            widget.revision.id,
            status: _status,
            solucion: _solution.text.trim().isEmpty ? null : _solution.text.trim(),
            horaSalida: exit == null ? null : '${exit.hour.toString().padLeft(2, '0')}:${exit.minute.toString().padLeft(2, '0')}',
          );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) Toast.error(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.revision;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${r.unidad?.numeroEconomico ?? ''} · ${r.dispEtiqueta}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(r.problema ?? '', style: const TextStyle(color: AppColors.ink2)),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: widget.states.containsKey(_status) ? _status : null,
          decoration: const InputDecoration(labelText: 'Estado'),
          items: [for (final e in widget.states.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _status = v ?? _status),
        ),
        const SizedBox(height: 12),
        TextField(controller: _solution, maxLines: 3, decoration: const InputDecoration(labelText: 'Solucion')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
            if (t != null) setState(() => _exit = t);
          },
          icon: const Icon(Icons.schedule),
          label: Text(_exit == null ? 'Hora de salida (opcional)' : 'Salida: ${_exit!.format(context)}'),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando...' : 'Guardar')),
      ]),
    );
  }
}

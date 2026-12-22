import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../data/models/agendamiento.dart';
import '../../data/repositories/repositories.dart';
import '../../services/session_service.dart';

/// Mantenimientos agendados: hoy, proximos 14 dias y vencidos.
class AgendamientosScreen extends StatelessWidget {
  const AgendamientosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Agendamientos'),
          bottom: const TabBar(tabs: [Tab(text: 'Hoy'), Tab(text: 'Proximos'), Tab(text: 'Vencidos')]),
        ),
        body: const TabBarView(children: [
          _ScheduleList(view: 'hoy'),
          _ScheduleList(view: 'proximos'),
          _ScheduleList(view: 'vencidos'),
        ]),
      ),
    );
  }
}

class _ScheduleList extends StatefulWidget {
  const _ScheduleList({required this.view});

  final String view;

  @override
  State<_ScheduleList> createState() => _ScheduleListState();
}

class _ScheduleListState extends State<_ScheduleList> with AutomaticKeepAliveClientMixin {
  List<Agendamiento> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await context.read<Repositories>().agendamientos.listar(widget.view);
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete(Agendamiento item) async {
    try {
      await context.read<Repositories>().agendamientos.cumplir(item.id);
      if (!mounted) return;
      Toast.show(context, 'Marcado como cumplido.');
      await _load();
    } on ApiException catch (e) {
      if (mounted) Toast.error(context, e);
    }
  }

  Future<void> _noShow(Agendamiento item) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _NoShowSheet(item: item),
    );
    if (done == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final canWrite = context.watch<SessionService>().user?.can('agendamientos:escribir') ?? false;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return ErrorRetry(message: _error!, onRetry: _load);
    if (_items.isEmpty) return const EmptyState(icon: Icons.event_available, text: 'Sin agendamientos.');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final item = _items[i];
          final days = item.diasRestantes;
          return SectionCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(item.unidad?.numeroEconomico ?? '-', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Expanded(child: Text(item.unidad?.zonaVisible ?? '', style: const TextStyle(color: AppColors.muted))),
                StatusBadge(
                  Fmt.fromApiDate(item.fechaAgendada),
                  color: (days ?? 0) < 0 ? AppColors.red : AppColors.blue,
                ),
              ]),
              if (item.unidad?.operador != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Operador: ${item.unidad!.operador!.nombre}', style: const TextStyle(color: AppColors.ink2)),
                ),
              if (canWrite) ...[
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(onPressed: () => _noShow(item), child: const Text('No se presento')),
                  const SizedBox(width: 6),
                  FilledButton.tonal(onPressed: () => _complete(item), child: const Text('Cumplido')),
                ]),
              ],
            ]),
          );
        },
      ),
    );
  }
}

class _NoShowSheet extends StatefulWidget {
  const _NoShowSheet({required this.item});

  final Agendamiento item;

  @override
  State<_NoShowSheet> createState() => _NoShowSheetState();
}

class _NoShowSheetState extends State<_NoShowSheet> {
  Map<String, String> _reasons = const {};
  String? _reason;
  DateTime? _newDate;
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    context.read<Repositories>().agendamientos.motivos().then((value) {
      if (mounted) setState(() => _reasons = value);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_reason == null) {
      Toast.show(context, 'Elige el motivo.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final date = _newDate;
      await context.read<Repositories>().agendamientos.noPresentado(
            widget.item.id,
            motivo: _reason!,
            fechaReprogramada: date == null ? null : Fmt.apiDate(date),
            observaciones: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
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
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Unidad ${widget.item.unidad?.numeroEconomico ?? ''} no se presento',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _reason,
          decoration: const InputDecoration(labelText: 'Motivo'),
          items: [for (final e in _reasons.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _reason = v),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: now.add(const Duration(days: 1)),
              firstDate: now,
              lastDate: now.add(const Duration(days: 120)),
            );
            if (picked != null) setState(() => _newDate = picked);
          },
          icon: const Icon(Icons.event),
          label: Text(_newDate == null ? 'Reprogramar (opcional)' : 'Nueva fecha: ${Fmt.date(_newDate!)}'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Observaciones')),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando...' : 'Guardar')),
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/persona.dart';
import '../../data/models/unidad.dart';
import '../../data/repositories/repositories.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// Eleccion de la persona (independiente de la unidad): operador del catalogo,
/// nuevo ingreso, posturero o prospecto. Opcionalmente muestra el historial de ajustes.
class PersonPicker extends StatefulWidget {
  const PersonPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.showHistory = false,
    this.errorText,
    this.suggested,
  });

  final PersonaSelection value;
  final ValueChanged<PersonaSelection> onChanged;
  final bool showHistory;
  final String? errorText;

  /// Operador asignado a la unidad elegida (solo como atajo, no se elige solo).
  final Operador? suggested;

  @override
  State<PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends State<PersonPicker> {
  late final TextEditingController _name = TextEditingController(text: widget.value.nombre);
  late final TextEditingController _key = TextEditingController(text: widget.value.clave);
  HistorialOperador? _history;
  bool _loadingHistory = false;
  String? _historyError;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _pickOperator() async {
    final selected = await showModalBottomSheet<Operador>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _OperatorSearchSheet(),
    );
    if (selected != null) _setOperator(selected);
  }

  void _setOperator(Operador operador) {
    widget.onChanged(widget.value.copyWith(operador: operador));
    _loadHistory(operador);
  }

  Future<void> _loadHistory(Operador operador) async {
    if (!widget.showHistory) return;
    setState(() {
      _loadingHistory = true;
      _history = null;
      _historyError = null;
    });
    try {
      final history = await context.read<Repositories>().catalog.historialOperador(operador.id);
      if (!mounted || widget.value.operador?.id != operador.id) return;
      setState(() => _history = history);
    } on ApiException catch (e) {
      // Sin conexion el documento se puede capturar igual; solo falta el historial
      if (mounted) setState(() => _historyError = e.isNetwork ? 'Sin conexion: no se pudo consultar el historial.' : e.message);
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final suggested = widget.suggested;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final tipo in PersonaTipo.values)
          ChoiceChip(
            label: Text(tipo.label),
            selected: value.tipo == tipo,
            onSelected: (_) => widget.onChanged(value.copyWith(tipo: tipo)),
          ),
      ]),
      const SizedBox(height: 12),
      if (value.tipo == PersonaTipo.operador) ...[
        SectionCard(
          onTap: _pickOperator,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: AppColors.blue50, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.badge_outlined, color: AppColors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: value.operador == null
                  ? const Text('Elige al operador', style: TextStyle(color: AppColors.muted, fontSize: 15))
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(value.operador!.nombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('Clave ${value.operador!.clave}', style: const TextStyle(color: AppColors.muted)),
                    ]),
            ),
            const Icon(Icons.search, color: AppColors.muted),
          ]),
        ),
        if (suggested != null && value.operador?.id != suggested.id)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _setOperator(suggested),
              icon: const Icon(Icons.person_pin_outlined, size: 18),
              label: Text('Usar al asignado: ${suggested.nombre}'),
            ),
          ),
      ] else ...[
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombre completo'),
          onChanged: (v) => widget.onChanged(value.copyWith(nombre: v)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _key,
          decoration: InputDecoration(
            labelText: value.tipo == PersonaTipo.nuevoIngreso ? 'Clave (obligatoria)' : 'Clave (opcional)',
            helperText: value.tipo == PersonaTipo.nuevoIngreso ? 'Se dara de alta en el catalogo de operadores.' : null,
          ),
          onChanged: (v) => widget.onChanged(value.copyWith(clave: v)),
        ),
      ],
      if (widget.errorText != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(widget.errorText!, style: const TextStyle(color: AppColors.red, fontSize: 12.5)),
        ),
      if (widget.showHistory && value.tipo == PersonaTipo.operador && value.operador != null) ...[
        const SizedBox(height: 10),
        _HistoryCard(history: _history, loading: _loadingHistory, error: _historyError),
      ],
    ]);
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.history, required this.loading, required this.error});

  final HistorialOperador? history;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final h = history;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.gold50, borderRadius: BorderRadius.circular(12)),
      child: loading
          ? const Row(children: [
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Text('Consultando historial...'),
            ])
          : h == null
              ? Text(error ?? 'Sin historial.', style: const TextStyle(color: AppColors.gold700))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: _Number(value: h.ajustes, label: 'Ajustes registrados')),
                    const SizedBox(width: 10),
                    Expanded(child: _Number(value: h.revisionesAdeudo, label: 'Revisiones de adeudo')),
                  ]),
                  if (h.ajustes > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Ultimo ajuste: ${h.ultimoAjuste ?? '-'} · ${h.ajustesUltimos90} en los ultimos 90 dias',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                      ),
                    ),
                ]),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.blue)),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }
}

class _OperatorSearchSheet extends StatefulWidget {
  const _OperatorSearchSheet();

  @override
  State<_OperatorSearchSheet> createState() => _OperatorSearchSheetState();
}

class _OperatorSearchSheetState extends State<_OperatorSearchSheet> {
  List<Operador> _all = const [];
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
      final list = await context.read<Repositories>().catalog.operadores(forceRefresh: force);
      if (mounted) setState(() => _all = list);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'No se pudo cargar la lista de operadores.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? _all
        : _all.where((o) => o.nombre.toLowerCase().contains(q) || o.clave.toLowerCase().contains(q)).toList();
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
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Nombre o clave'),
                  onChanged: (v) => setState(() => _query = v),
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
                        ? const EmptyState(icon: Icons.search_off, text: 'Sin coincidencias. Si es nuevo, usa "Nuevo ingreso".')
                        : ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (_, i) {
                              final o = results[i];
                              return ListTile(
                                title: Text(o.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('Clave ${o.clave}'),
                                onTap: () => Navigator.of(context).pop(o),
                              );
                            },
                          ),
          ),
        ]),
      ),
    );
  }
}

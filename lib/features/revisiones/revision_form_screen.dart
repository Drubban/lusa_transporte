import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/unit_picker.dart';
import '../../data/repositories/repositories.dart';

/// Alta de una revision de optocontrol desde el celular.
class RevisionFormScreen extends StatefulWidget {
  const RevisionFormScreen({super.key, required this.devices, required this.states});

  final Map<String, String> devices;
  final Map<String, String> states;

  @override
  State<RevisionFormScreen> createState() => _RevisionFormScreenState();
}

class _RevisionFormScreenState extends State<RevisionFormScreen> {
  UnitSelection? _unit;
  String? _device;
  String _status = 'pendiente';
  TimeOfDay? _entry = TimeOfDay.now();
  final _problem = TextEditingController();
  final _solution = TextEditingController();
  bool _saving = false;
  Map<String, String> _errors = {};

  @override
  void dispose() {
    _problem.dispose();
    _solution.dispose();
    super.dispose();
  }

  String? _fmt(TimeOfDay? t) => t == null ? null : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    final errors = <String, String>{};
    if (_unit?.unidadId == null) errors['unidad_id'] = 'Elige la unidad (se requiere conexion).';
    if (_device == null) errors['disp'] = 'Elige el dispositivo.';
    if (_problem.text.trim().isEmpty) errors['problema'] = 'Describe el problema.';
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    setState(() => _saving = true);
    try {
      await context.read<Repositories>().revisiones.crear({
        'unidad_id': _unit!.unidadId,
        'disp': _device,
        'fecha_reporte': Fmt.apiDate(DateTime.now()),
        'hora_entrada': _fmt(_entry),
        'problema': _problem.text.trim(),
        'solucion': _solution.text.trim().isEmpty ? null : _solution.text.trim(),
        'status': _status,
      });
      if (!mounted) return;
      Toast.show(context, 'Revision registrada.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {for (final entry in e.fieldErrors.entries) entry.key: entry.value.first});
      Toast.error(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva revision')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        UnitPicker(value: _unit, onChanged: (v) => setState(() => _unit = v), errorText: _errors['unidad_id']),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _device,
          decoration: InputDecoration(labelText: 'Dispositivo', errorText: _errors['disp']),
          items: [for (final e in widget.devices.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _device = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _problem,
          maxLines: 3,
          decoration: InputDecoration(labelText: 'Problema', errorText: _errors['problema']),
        ),
        const SizedBox(height: 12),
        TextField(controller: _solution, maxLines: 2, decoration: const InputDecoration(labelText: 'Solucion (opcional)')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: widget.states.containsKey(_status) ? _status : null,
          decoration: const InputDecoration(labelText: 'Estado'),
          items: [for (final e in widget.states.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _status = v ?? 'pendiente'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final t = await showTimePicker(context: context, initialTime: _entry ?? TimeOfDay.now());
            setState(() => _entry = t);
          },
          icon: const Icon(Icons.schedule),
          label: Text(_entry == null ? 'Sin hora de entrada' : 'Hora de entrada: ${_fmt(_entry)}'),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando...' : 'Guardar revision')),
      ]),
    );
  }
}

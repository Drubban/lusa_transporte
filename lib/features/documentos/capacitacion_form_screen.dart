import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:signature/signature.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/person_picker.dart';
import '../../core/widgets/signature_field.dart';
import '../../core/widgets/unit_picker.dart';
import '../../data/models/persona.dart';
import '../../data/repositories/repositories.dart';

/// Conformidad de capacitacion del operador.
class CapacitacionFormScreen extends StatefulWidget {
  const CapacitacionFormScreen({super.key});

  @override
  State<CapacitacionFormScreen> createState() => _CapacitacionFormScreenState();
}

class _CapacitacionFormScreenState extends State<CapacitacionFormScreen> {
  UnitSelection? _unit;
  final _type = TextEditingController();
  final _instructor = TextEditingController();
  final _hours = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _expires;
  final SignatureController _operatorSignature = SignatureField.newController();
  final SignatureController _instructorSignature = SignatureField.newController();
  bool _saving = false;
  String? _unitError;
  PersonaSelection _person = const PersonaSelection();
  String? _personError;

  @override
  void dispose() {
    _type.dispose();
    _instructor.dispose();
    _hours.dispose();
    _notes.dispose();
    _operatorSignature.dispose();
    _instructorSignature.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_unit?.unidadId == null) {
      setState(() => _unitError = 'Elige la unidad (escaneando con conexion o desde la lista).');
      return;
    }
    final personError = _person.validate();
    if (personError != null) {
      setState(() => _personError = personError);
      return;
    }
    setState(() {
      _saving = true;
      _unitError = null;
      _personError = null;
    });
    try {
      final operatorPng = await SignatureField.export(_operatorSignature);
      final instructorPng = await SignatureField.export(_instructorSignature);
      final now = DateTime.now();
      final expires = _expires;
      final payload = <String, dynamic>{
        'unidad_id': _unit!.unidadId,
        ..._person.toPayload(),
        'tipo_capacitacion': _type.text.trim().isEmpty ? null : _type.text.trim(),
        'instructor': _instructor.text.trim().isEmpty ? null : _instructor.text.trim(),
        'duracion_horas': double.tryParse(_hours.text.replaceAll(',', '.')),
        'observaciones': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        'fecha': Fmt.apiDate(now),
        'hora': Fmt.time(now),
        'fecha_vencimiento': expires == null ? null : Fmt.apiDate(expires),
        'vigente': true,
        'firmas': {
          if (operatorPng != null) 'operador': operatorPng,
          if (instructorPng != null) 'instructor': instructorPng,
        },
      };
      if (!mounted) return;
      final result = await context.read<Repositories>().documentos.guardar(
            'capacitacion',
            payload,
            label: '${_unit!.unidad?.numeroEconomico ?? ''} · ${_person.operador?.nombre ?? _person.nombre}',
          );
      if (!mounted) return;
      Toast.show(context, result.queued ? 'Sin conexion: la capacitacion se enviara automaticamente.' : 'Capacitacion ${result.value} guardada.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) Toast.error(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conformidad de capacitacion')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
        UnitPicker(value: _unit, onChanged: (v) => setState(() => _unit = v), errorText: _unitError),
        const SizedBox(height: 18),
        const FormSectionTitle('Persona capacitada'),
        PersonPicker(
          value: _person,
          errorText: _personError,
          suggested: _unit?.unidad?.operador,
          onChanged: (v) => setState(() => _person = v),
        ),
        const SizedBox(height: 16),
        TextField(controller: _type, decoration: const InputDecoration(labelText: 'Tipo de capacitacion')),
        const SizedBox(height: 12),
        TextField(controller: _instructor, decoration: const InputDecoration(labelText: 'Instructor / Ing. a cargo')),
        const SizedBox(height: 12),
        TextField(
          controller: _hours,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Duracion (horas)'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: now.add(const Duration(days: 365)),
              firstDate: now.add(const Duration(days: 1)),
              lastDate: now.add(const Duration(days: 365 * 5)),
            );
            if (picked != null) setState(() => _expires = picked);
          },
          icon: const Icon(Icons.event),
          label: Text(_expires == null ? 'Fecha de vencimiento (opcional)' : 'Vence: ${Fmt.date(_expires!)}'),
        ),
        const SizedBox(height: 12),
        TextField(controller: _notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Observaciones')),
        const SizedBox(height: 18),
        const FormSectionTitle('Firmas'),
        SignatureField(label: 'Firma del operador', controller: _operatorSignature),
        const SizedBox(height: 14),
        SignatureField(label: 'Firma del instructor / Ing. a cargo', controller: _instructorSignature),
        const SizedBox(height: 20),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando...' : 'Guardar capacitacion')),
      ]),
    );
  }
}

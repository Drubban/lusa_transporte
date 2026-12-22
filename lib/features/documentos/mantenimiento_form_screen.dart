import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:signature/signature.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/person_picker.dart';
import '../../core/widgets/signature_field.dart';
import '../../core/widgets/unit_picker.dart';
import '../../data/models/json_utils.dart';
import '../../data/models/persona.dart';
import '../../data/repositories/repositories.dart';

/// Formato de servicio y analisis de equipos tecnologicos (mismo formulario que el panel).
class MantenimientoFormScreen extends StatefulWidget {
  const MantenimientoFormScreen({super.key});

  @override
  State<MantenimientoFormScreen> createState() => _MantenimientoFormScreenState();
}

class _MantenimientoFormScreenState extends State<MantenimientoFormScreen> {
  static const _fallbackTechnologies = {
    'barras': 'Barras', 'gps': 'GPS', 'varilla': 'Varilla', 'telpo': 'Telpo', 'mdvr': 'MDVR', 'camaras': 'Camaras',
  };
  static const _fallbackSignatures = {
    'operador': 'Firma del operador', 'ingeniero': 'Firma del ingeniero a cargo', 'tabulacion': 'Firma de tabulacion',
  };

  UnitSelection? _unit;
  Map<String, String> _technologies = _fallbackTechnologies;
  Map<String, String> _signatureLabels = _fallbackSignatures;
  final Set<String> _selectedTech = {};
  final Set<int> _camerasOk = {};
  String? _barsTest;
  final _comments = TextEditingController();
  PersonaSelection _person = const PersonaSelection();
  String? _personError;
  final Map<String, SignatureController> _signatures = {};
  bool _saving = false;
  String? _unitError;

  @override
  void initState() {
    super.initState();
    _initSignatures();
    context.read<Repositories>().catalog.catalogosDocumento().then((body) {
      if (!mounted) return;
      final tech = jOptions(body['tecnologias']);
      final signatures = jOptions(body['firmas_mantenimiento']);
      setState(() {
        if (tech.isNotEmpty) _technologies = tech;
        if (signatures.isNotEmpty) {
          _signatureLabels = signatures;
          _initSignatures();
        }
      });
    }).catchError((_) {});
  }

  void _initSignatures() {
    for (final key in _signatureLabels.keys) {
      _signatures.putIfAbsent(key, SignatureField.newController);
    }
  }

  @override
  void dispose() {
    _comments.dispose();
    for (final c in _signatures.values) {
      c.dispose();
    }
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
    if (_selectedTech.isEmpty) {
      Toast.show(context, 'Marca al menos una tecnologia reportada.', error: true);
      return;
    }
    setState(() {
      _saving = true;
      _unitError = null;
      _personError = null;
    });
    try {
      final firmas = <String, String>{};
      for (final entry in _signatures.entries) {
        final png = await SignatureField.export(entry.value);
        if (png != null) firmas[entry.key] = png;
      }
      final now = DateTime.now();
      final payload = <String, dynamic>{
        'unidad_id': _unit!.unidadId,
        ..._person.toPayload(),
        'tecnologias': _selectedTech.toList(),
        'camaras': _camerasOk.toList()..sort(),
        'prueba_barras': _barsTest,
        'comentarios': _comments.text.trim().isEmpty ? null : _comments.text.trim(),
        'fecha': Fmt.apiDate(now),
        'hora': Fmt.time(now),
        'vigente': true,
        if (firmas.isNotEmpty) 'firmas': firmas,
      };
      if (!mounted) return;
      final result = await context.read<Repositories>().documentos.guardar(
            'mantenimiento',
            payload,
            label: _unit!.unidad?.numeroEconomico ?? '',
          );
      if (!mounted) return;
      Toast.show(context, result.queued ? 'Sin conexion: el documento se enviara automaticamente.' : 'Documento ${result.value} guardado.');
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
      appBar: AppBar(title: const Text('Documento de mantenimiento')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
        UnitPicker(value: _unit, onChanged: (v) => setState(() => _unit = v), errorText: _unitError),
        const SizedBox(height: 18),
        const FormSectionTitle('¿Quien trae la unidad?'),
        PersonPicker(
          value: _person,
          showHistory: true,
          errorText: _personError,
          suggested: _unit?.unidad?.operador,
          onChanged: (v) => setState(() => _person = v),
        ),
        const SizedBox(height: 18),
        const FormSectionTitle('Tecnologia reportada'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in _technologies.entries)
            FilterChip(
              label: Text(e.value),
              selected: _selectedTech.contains(e.key),
              onSelected: (on) => setState(() => on ? _selectedTech.add(e.key) : _selectedTech.remove(e.key)),
            ),
        ]),
        const SizedBox(height: 16),
        const FormSectionTitle('Camaras funcionando'),
        Wrap(spacing: 8, children: [
          for (var n = 1; n <= 4; n++)
            FilterChip(
              label: Text('Camara $n'),
              selected: _camerasOk.contains(n),
              onSelected: (on) => setState(() => on ? _camerasOk.add(n) : _camerasOk.remove(n)),
            ),
        ]),
        const SizedBox(height: 16),
        DropdownButtonFormField<String?>(
          initialValue: _barsTest,
          decoration: const InputDecoration(labelText: 'Prueba de barras'),
          items: const [
            DropdownMenuItem(value: null, child: Text('No aplica')),
            DropdownMenuItem(value: 'SI', child: Text('Si')),
            DropdownMenuItem(value: 'NO', child: Text('No')),
          ],
          onChanged: (v) => setState(() => _barsTest = v),
        ),
        const SizedBox(height: 12),
        TextField(controller: _comments, maxLines: 3, decoration: const InputDecoration(labelText: 'Comentarios')),
        const SizedBox(height: 18),
        const FormSectionTitle('Firmas'),
        for (final e in _signatureLabels.entries)
          if (_signatures[e.key] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SignatureField(label: e.value, controller: _signatures[e.key]!),
            ),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando...' : 'Guardar documento')),
      ]),
    );
  }
}

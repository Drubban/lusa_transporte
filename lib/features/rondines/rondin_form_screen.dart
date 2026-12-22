import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/unit_picker.dart';
import '../../data/models/rondin.dart';
import '../../data/repositories/repositories.dart';
import 'equipment_state_selector.dart';

/// Registro de una unidad durante el rondin. "Guardar y siguiente" deja el
/// formulario limpio para la proxima unidad sin salir de la pantalla.
class RondinFormScreen extends StatefulWidget {
  const RondinFormScreen({super.key, this.reviewedUnitIds = const {}});

  /// Unidades ya registradas hoy (para avisar si se repite una).
  final Set<String> reviewedUnitIds;

  @override
  State<RondinFormScreen> createState() => _RondinFormScreenState();
}

class _RondinFormScreenState extends State<RondinFormScreen> {
  final _notes = TextEditingController();
  final _picker = ImagePicker();
  final _scroll = ScrollController();

  UnitSelection? _unit;
  DateTime _when = DateTime.now();
  bool _withoutBattery = false;
  final Map<String, EquipmentState?> _states = {for (final key in rondinEquipments.keys) key: null};
  Uint8List? _photo;
  bool _saving = false;
  int _savedCount = 0;
  Map<String, String> _errors = {};
  late Set<String> _reviewed;

  @override
  void initState() {
    super.initState();
    _reviewed = {...widget.reviewedUnitIds};
  }

  @override
  void dispose() {
    _notes.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _takePhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: AppConfig.photoMaxSide,
        maxHeight: AppConfig.photoMaxSide,
        imageQuality: AppConfig.photoQuality,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) Toast.show(context, 'No se pudo abrir la camara. Revisa el permiso de camara.', error: true);
    }
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time == null) return;
    setState(() => _when = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  bool _validate() {
    final errors = <String, String>{};
    if (_unit == null) errors['unidad_id'] = 'Escanea o busca la unidad.';
    if (!_withoutBattery) {
      rondinEquipments.forEach((key, label) {
        if (_states[key] == null) errors[key] = 'Marca el estado de $label o activa "Sin batería".';
      });
    }
    setState(() => _errors = errors);
    return errors.isEmpty;
  }

  Future<void> _save({required bool next}) async {
    if (_saving || !_validate()) {
      if (_errors.isNotEmpty) _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    final unit = _unit!;
    final payload = <String, dynamic>{
      'uuid': RondinRepository.newUuid(),
      if (unit.unidadId != null) 'unidad_id': unit.unidadId else 'token_qr': unit.tokenQr,
      'fecha': Fmt.apiDate(_when),
      'hora': Fmt.time(_when),
      'sin_bateria': _withoutBattery,
      for (final key in rondinEquipments.keys) key: _withoutBattery ? null : _states[key]?.value,
      if (_notes.text.trim().isNotEmpty) 'observaciones': _notes.text.trim(),
      if (_photo != null) 'foto_base64': base64Encode(_photo!),
    };

    setState(() => _saving = true);
    try {
      final result = await context.read<Repositories>().rondines.guardar(
            payload,
            label: unit.unidad?.numeroEconomico ?? 'Unidad por QR',
          );
      if (!mounted) return;
      _savedCount++;
      if (unit.unidadId != null) _reviewed.add(unit.unidadId!);
      final name = unit.unidad?.numeroEconomico ?? 'La unidad';
      Toast.show(
        context,
        result.queued ? 'Sin conexion: $name quedo guardada en el celular y se enviara sola.' : '$name registrada.',
      );
      if (next) {
        _reset();
      } else {
        Navigator.of(context).pop(_savedCount);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {for (final entry in e.fieldErrors.entries) entry.key: entry.value.first});
      Toast.error(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _reset() {
    setState(() {
      _unit = null;
      _when = DateTime.now();
      _withoutBattery = false;
      for (final key in rondinEquipments.keys) {
        _states[key] = null;
      }
      _photo = null;
      _notes.clear();
      _errors = {};
    });
    _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final unitId = _unit?.unidadId;
    final repeated = unitId != null && _reviewed.contains(unitId);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).pop(_savedCount);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Registrar unidad'),
          actions: [
            if (_savedCount > 0)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: StatusBadge('$_savedCount en esta tanda', color: AppColors.green, icon: Icons.check),
                ),
              ),
          ],
        ),
        body: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            UnitPicker(
              value: _unit,
              onChanged: (value) => setState(() {
                _unit = value;
                _errors.remove('unidad_id');
              }),
              errorText: _errors['unidad_id'],
              warning: repeated ? 'Esta unidad ya se registro hoy. Puedes guardarla otra vez si la volviste a revisar.' : null,
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: _pickDateTime,
              child: Row(children: [
                const Icon(Icons.schedule, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(child: Text('${Fmt.date(_when)}  ·  ${Fmt.time(_when)}', style: const TextStyle(fontWeight: FontWeight.w600))),
                const Text('Cambiar', style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 16),
            _batterySwitch(),
            const SizedBox(height: 16),
            for (final entry in rondinEquipments.entries) ...[
              EquipmentStateSelector(
                label: entry.value,
                value: _states[entry.key],
                enabled: !_withoutBattery,
                errorText: _withoutBattery ? null : _errors[entry.key],
                onChanged: (state) => setState(() {
                  _states[entry.key] = state;
                  _errors.remove(entry.key);
                }),
              ),
              const SizedBox(height: 18),
            ],
            const FormSectionTitle('Foto de la unidad (opcional)'),
            _photoBlock(),
            const SizedBox(height: 18),
            TextField(
              controller: _notes,
              maxLines: 3,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Observaciones (opcional)', alignLabelWithHint: true),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _save(next: false),
                  child: const Text('Guardar y salir'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _saving ? null : () => _save(next: true),
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.arrow_forward),
                  label: const Text('Guardar y siguiente'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _batterySwitch() {
    return Material(
      color: _withoutBattery ? AppColors.ink : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: _withoutBattery ? AppColors.ink : AppColors.line),
      ),
      child: SwitchListTile(
        value: _withoutBattery,
        onChanged: (value) => setState(() => _withoutBattery = value),
        secondary: Icon(Icons.battery_alert_outlined, color: _withoutBattery ? Colors.white : AppColors.ink2),
        title: Text('Unidad sin batería',
            style: TextStyle(fontWeight: FontWeight.w700, color: _withoutBattery ? Colors.white : AppColors.ink)),
        subtitle: Text('No se registra el estado de los equipos.',
            style: TextStyle(color: _withoutBattery ? Colors.white70 : AppColors.muted)),
      ),
    );
  }

  Widget _photoBlock() {
    final photo = _photo;
    if (photo != null) {
      return Stack(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(photo, height: 200, width: double.infinity, fit: BoxFit.cover),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Row(children: [
            IconButton.filledTonal(
              tooltip: 'Tomar otra',
              onPressed: () => _takePhoto(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
            ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              tooltip: 'Quitar foto',
              onPressed: () => setState(() => _photo = null),
              icon: const Icon(Icons.delete_outline),
            ),
          ]),
        ),
      ]);
    }
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          onPressed: () => _takePhoto(ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Tomar foto'),
        ),
      ),
      const SizedBox(width: 10),
      IconButton.outlined(
        tooltip: 'Elegir de la galeria',
        onPressed: () => _takePhoto(ImageSource.gallery),
        icon: const Icon(Icons.photo_library_outlined),
      ),
    ]);
  }
}

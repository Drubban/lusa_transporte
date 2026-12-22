import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/sync_badge.dart';
import '../../data/models/rondin.dart';
import '../../data/repositories/repositories.dart';
import '../../services/sync_service.dart';
import 'equipment_state_selector.dart';
import 'rondin_form_screen.dart';

/// Checklist de rondines nocturnos: lo registrado en el dia y el reporte en PDF.
class RondinScreen extends StatefulWidget {
  const RondinScreen({super.key});

  @override
  State<RondinScreen> createState() => _RondinScreenState();
}

class _RondinScreenState extends State<RondinScreen> {
  DateTime _date = DateTime.now();
  List<Rondin> _records = const [];
  List<Rondin> _pending = const [];
  RondinResumen? _summary;
  bool _loading = true;
  bool _sharing = false;
  String? _error;

  bool get _isToday => Fmt.isSameDay(_date, DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<Repositories>().rondines;
    final fecha = Fmt.apiDate(_date);
    setState(() {
      _loading = true;
      _error = null;
    });
    final pending = await repo.pendientes(fecha);
    try {
      final (records, summary) = await repo.delDia(fecha);
      if (!mounted) return;
      setState(() {
        _records = records;
        _summary = summary;
        _pending = pending;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _pending = pending;
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    await _load();
  }

  Future<void> _newRecord() async {
    final reviewed = _records.map((r) => r.unidad?.id).whereType<String>().toSet();
    await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => RondinFormScreen(reviewedUnitIds: reviewed)),
    );
    if (!mounted) return;
    await context.read<SyncService>().refreshCounts();
    await _load();
  }

  Future<void> _sharePdf() async {
    final withPhotos = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reporte del rondín'),
        content: const Text('¿Incluir las fotos de las unidades en el PDF?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Sin fotos')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Con fotos')),
        ],
      ),
    );
    if (withPhotos == null || !mounted) return;

    setState(() => _sharing = true);
    try {
      final fecha = Fmt.apiDate(_date);
      final bytes = await context.read<Repositories>().rondines.pdf(fecha, fotos: withPhotos);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Reporte_rondin_$fecha.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Reporte de rondín ${Fmt.date(_date)}',
        text: 'Reporte de rondín nocturno del ${Fmt.date(_date)}',
      ));
    } on ApiException catch (e) {
      if (mounted) Toast.error(context, e);
    } catch (_) {
      if (mounted) Toast.show(context, 'No se pudo generar o compartir el PDF.', error: true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _records.length + _pending.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rondín nocturno'),
        actions: [
          const SyncBadge(),
          IconButton(tooltip: 'Cambiar fecha', onPressed: _pickDate, icon: const Icon(Icons.calendar_month_outlined)),
          IconButton(
            tooltip: 'Compartir PDF',
            onPressed: (_records.isEmpty || _sharing) ? null : _sharePdf,
            icon: _sharing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      floatingActionButton: _isToday
          ? FloatingActionButton.extended(
              onPressed: _newRecord,
              icon: const Icon(Icons.add),
              label: const Text('Registrar unidad'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            Text(
              Fmt.longDate(_date),
              style: const TextStyle(fontSize: 15, color: AppColors.muted, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            _summaryCard(),
            const SizedBox(height: 14),
            if (_loading && total == 0)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_error != null && _records.isEmpty)
              ErrorRetry(message: _error!, onRetry: _load)
            else if (total == 0)
              EmptyState(
                icon: Icons.nights_stay_outlined,
                text: _isToday ? 'Aun no registras unidades hoy.' : 'No hay registros en esta fecha.',
              )
            else ...[
              for (final record in _pending) _RondinTile(record: record),
              for (final record in _records.reversed) _RondinTile(record: record),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryCard() {
    final s = _summary;
    final period = (s?.primera != null && s?.ultima != null) ? 'De las ${s!.primera} a las ${s.ultima}' : 'Sin registros enviados';
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('${(s?.total ?? 0) + _pending.length}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(width: 8),
          Expanded(child: Text('unidades revisadas\n$period', style: const TextStyle(color: AppColors.muted, height: 1.3))),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          StatusBadge('Todo encendido: ${s?.todoEncendido ?? 0}', color: AppColors.green, icon: Icons.check_circle),
          StatusBadge('Con falla: ${(s?.conFalla ?? 0) - (s?.sinBateria ?? 0)}', color: AppColors.gold700, icon: Icons.warning_amber),
          StatusBadge('Sin batería: ${s?.sinBateria ?? 0}', color: Colors.white, background: AppColors.ink, icon: Icons.battery_alert),
          if (_pending.isNotEmpty)
            StatusBadge('Por enviar: ${_pending.length}', color: AppColors.purple, icon: Icons.cloud_upload_outlined),
        ]),
      ]),
    );
  }
}

class _RondinTile extends StatelessWidget {
  const _RondinTile({required this.record});

  final Rondin record;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SectionCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(record.unidadVisible, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            if (record.unidad?.zonaVisible.isNotEmpty ?? false)
              Text(record.unidad!.zonaVisible, style: const TextStyle(color: AppColors.muted)),
            const Spacer(),
            if (record.tieneFoto) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.photo_camera, size: 16, color: AppColors.muted)),
            Text(record.hora, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink2)),
          ]),
          const SizedBox(height: 10),
          if (record.sinBateria)
            const StatusBadge('Sin batería', color: Colors.white, background: AppColors.ink, icon: Icons.battery_alert)
          else
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final entry in rondinEquipments.entries)
                _stateChip(entry.value, record.states[entry.key]),
            ]),
          if ((record.observaciones ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(record.observaciones!, style: const TextStyle(color: AppColors.ink2)),
          ],
          if (record.pendiente) ...[
            const SizedBox(height: 8),
            const StatusBadge('Guardado en el celular, pendiente de enviar', color: AppColors.purple, icon: Icons.cloud_off),
          ],
        ]),
      ),
    );
  }

  Widget _stateChip(String label, EquipmentState? state) {
    if (state == null) return StatusBadge('$label: -', color: AppColors.muted);
    return StatusBadge(
      '$label: ${state.shortLabel}',
      color: state == EquipmentState.revision ? AppColors.gold700 : EquipmentStateStyle.color(state),
      icon: EquipmentStateStyle.icon(state),
    );
  }
}

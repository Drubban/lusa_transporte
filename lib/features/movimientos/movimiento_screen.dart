import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/sync_badge.dart';
import '../../core/widgets/unit_picker.dart';
import '../../data/models/movimiento.dart';
import '../../data/models/usuario.dart';
import '../../data/repositories/repositories.dart';
import '../../services/session_service.dart';
import '../scanner/scanner_screen.dart';

/// Entrada o salida de una unidad al departamento escaneando su QR.
class MovimientoScreen extends StatefulWidget {
  const MovimientoScreen({super.key});

  @override
  State<MovimientoScreen> createState() => _MovimientoScreenState();
}

class _MovimientoScreenState extends State<MovimientoScreen> {
  final _notes = TextEditingController();
  String? _token;
  // Unidad elegida de la lista cuando no se pudo escanear
  String? _unitId;
  QrLookup? _lookup;
  String _tipo = 'entrada';
  bool _busy = false;
  bool _offline = false;
  List<Departamento> _departments = const [];
  Departamento? _department;

  Usuario? _user;

  @override
  void initState() {
    super.initState();
    _user = context.read<SessionService>().user;
    _department = _user?.departamento;
    // Los usuarios del panel no tienen departamento fijo: eligen uno
    if (_department == null) _loadDepartments();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadDepartments() async {
    try {
      final list = await context.read<Repositories>().catalog.departamentos();
      if (mounted) setState(() => _departments = list);
    } catch (_) {}
  }

  Future<void> _scan() async {
    final token = await ScannerScreen.scan(context);
    if (token == null || !mounted) return;
    await _lookupUnit(token: token);
  }

  /// Alternativa sin camara: elegir la unidad de la lista.
  Future<void> _pickFromList() async {
    final unit = await pickUnitFromList(context);
    if (unit == null || !mounted) return;
    await _lookupUnit(unitId: unit.id);
  }

  bool get _hasUnit => _token != null || _unitId != null;

  Future<void> _lookupUnit({String? token, String? unitId}) async {
    setState(() {
      _token = token;
      _unitId = unitId;
      _lookup = null;
      _offline = false;
      _busy = true;
    });
    try {
      final lookup = await context.read<Repositories>().catalog.porQr(token, departamentoId: _department?.id, unidadId: unitId);
      if (!mounted) return;
      setState(() {
        _lookup = lookup;
        _tipo = lookup.tipoSugerido;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isNetwork && token != null) {
        setState(() => _offline = true);
      } else {
        setState(() {
          _token = null;
          _unitId = null;
        });
        Toast.error(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _register() async {
    if (!_hasUnit) return;
    if (_department == null && _user?.departamento == null) {
      Toast.show(context, 'Elige el departamento.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await context.read<Repositories>().movimientos.registrar(
            tokenQr: _token,
            unidadId: _token == null ? _unitId : null,
            departamentoId: _user?.departamento == null ? _department?.id : null,
            // Sin conexion el servidor decide si es entrada o salida al sincronizar
            tipo: _offline ? null : _tipo,
            observaciones: _notes.text,
            label: _lookup?.unidad.numeroEconomico ?? 'Unidad por QR',
          );
      if (!mounted) return;
      Toast.show(
        context,
        result.queued
            ? 'Sin conexion: el movimiento se guardo y se enviara solo.'
            : '${_tipo == 'entrada' ? 'Entrada' : 'Salida'} registrada.',
      );
      setState(() {
        _token = null;
        _unitId = null;
        _lookup = null;
        _notes.clear();
      });
    } on ApiException catch (e) {
      if (mounted) Toast.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lookup = _lookup;
    return Scaffold(
      appBar: AppBar(title: const Text('Entrada / salida'), actions: const [SyncBadge()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_user?.departamento == null) ...[
          DropdownButtonFormField<String>(
            initialValue: _department?.id,
            decoration: const InputDecoration(labelText: 'Departamento'),
            items: [for (final d in _departments) DropdownMenuItem(value: d.id, child: Text(d.nombre))],
            onChanged: (id) => setState(() => _department = _departments.where((d) => d.id == id).firstOrNull),
          ),
          const SizedBox(height: 14),
        ] else
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('Departamento: ${_user!.departamento!.nombre}', style: const TextStyle(color: AppColors.muted)),
          ),
        if (_busy && lookup == null)
          const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (!_hasUnit)
          EmptyState(
            icon: Icons.qr_code_2,
            text: 'Escanea el QR pegado en la unidad.',
            action: Column(mainAxisSize: MainAxisSize.min, children: [
              FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Escanear QR')),
              const SizedBox(height: 8),
              TextButton.icon(onPressed: _pickFromList, icon: const Icon(Icons.search), label: const Text('Buscar la unidad en la lista')),
            ]),
          )
        else ...[
          if (lookup != null) _unitCard(lookup) else _offlineCard(),
          const SizedBox(height: 16),
          if (!_offline)
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'entrada', label: Text('Entrada'), icon: Icon(Icons.login)),
                ButtonSegment(value: 'salida', label: Text('Salida'), icon: Icon(Icons.logout)),
              ],
              selected: {_tipo},
              onSelectionChanged: (value) => setState(() => _tipo = value.first),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _notes,
            maxLines: 2,
            maxLength: 1000,
            decoration: const InputDecoration(labelText: 'Observaciones (opcional)'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy ? null : _register,
            icon: const Icon(Icons.check),
            label: Text(_offline ? 'Guardar movimiento' : 'Registrar ${_tipo == 'entrada' ? 'entrada' : 'salida'}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: _busy ? null : _scan, icon: const Icon(Icons.qr_code_scanner), label: const Text('Escanear otra unidad')),
        ],
      ]),
    );
  }

  Widget _unitCard(QrLookup lookup) {
    final unit = lookup.unidad;
    final warnings = <String>[
      if (lookup.dentroDe != null) 'La unidad aparece dentro de ${lookup.dentroDe}. Al registrar la entrada se cerrara esa estancia.',
      if (lookup.estanciaAbierta != null) 'Entro a las ${Fmt.fromApiDateTime(lookup.estanciaAbierta!.fechaHora)}.',
      if (lookup.agendamientoPendiente != null) 'Tiene mantenimiento agendado para el ${Fmt.fromApiDate(lookup.agendamientoPendiente)}.',
    ];
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(unit.numeroEconomico, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        if ((unit.nombre ?? '').isNotEmpty || unit.zonaVisible.isNotEmpty)
          Text([unit.nombre, unit.zonaVisible].where((e) => e != null && e.isNotEmpty).join(' · '),
              style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 10),
        DetailRow('Operador', unit.operador == null ? null : '${unit.operador!.nombre} (${unit.operador!.clave})'),
        DetailRow('Sugerido', lookup.tipoSugerido == 'entrada' ? 'Entrada' : 'Salida'),
        for (final w in warnings)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.gold50, borderRadius: BorderRadius.circular(10)),
            child: Text(w, style: const TextStyle(color: AppColors.gold700)),
          ),
      ]),
    );
  }

  Widget _offlineCard() {
    return const SectionCard(
      child: Row(children: [
        Icon(Icons.cloud_off, color: AppColors.purple),
        SizedBox(width: 12),
        Expanded(
          child: Text('Sin conexion. El movimiento se guardara en el celular; el servidor decidira si es entrada o salida al enviarlo.'),
        ),
      ]),
    );
  }
}

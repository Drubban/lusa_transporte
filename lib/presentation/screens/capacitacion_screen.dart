// lib/presentation/screens/capacitacion_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:intl/intl.dart';
import 'package:lusa_transporte/data/repositories/AsignacionRepository.dart';
import 'package:lusa_transporte/data/models/asignacion_model.dart';
import 'package:lusa_transporte/data/models/documento_capacitacion_model.dart';
import 'package:lusa_transporte/data/repositories/documento_capacitacion_repository.dart';
import 'package:lusa_transporte/services/sync_manager.dart';
import 'package:lusa_transporte/core/utils/network_connectivity.dart';

class CapacitacionScreen extends StatefulWidget {
  final String? qrCode;
  final String? unidadInfo;
  const CapacitacionScreen({super.key, this.qrCode, this.unidadInfo});

  @override
  State<CapacitacionScreen> createState() => _CapacitacionScreenState();
}

class _CapacitacionScreenState extends State<CapacitacionScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime _fecha = DateTime.now();
  TimeOfDay _hora = TimeOfDay.now();

  List<AsignacionModel> _asignaciones = [];
  int? _selectedAsignacionId;
  bool _cargandoAsignaciones = true;

  final List<String> _zonas = ['reyes', 'apaxco', 'citrus'];
  String? _zonaSeleccionada;

  final SignatureController _firmaOperadorController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
  );
  final SignatureController _firmaIngController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
  );

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cargarAsignaciones();
  }

  Future<void> _cargarAsignaciones() async {
    setState(() => _cargandoAsignaciones = true);
    final repo = AsignacionRepository();
    final asignaciones = await repo.getAsignaciones();
    setState(() {
      _asignaciones = asignaciones;
      _cargandoAsignaciones = false;
    });
  }

  Future<void> _seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _fecha = picked);
  }

  Future<void> _seleccionarHora() async {
    final picked = await showTimePicker(context: context, initialTime: _hora);
    if (picked != null) setState(() => _hora = picked);
  }

  Future<void> _guardarDocumento() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAsignacionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione una asignación')),
      );
      return;
    }
    if (_zonaSeleccionada == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Seleccione una zona')));
      return;
    }
    if (_firmaOperadorController.isEmpty || _firmaIngController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ambas firmas son requeridas')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final firmaOpBytes = await _firmaOperadorController.toPngBytes();
    final firmaIngBytes = await _firmaIngController.toPngBytes();

    final doc = DocumentoCapacitacionModel(
      asignacionId: _selectedAsignacionId!,
      zona: _zonaSeleccionada!,
      fecha: DateFormat('yyyy-MM-dd').format(_fecha),
      hora: _hora.format(context),
      firmaOperador: base64Encode(firmaOpBytes!),
      firmaIng: base64Encode(firmaIngBytes!),
    );

    final repo = DocumentoCapacitacionRepository();
    await repo.guardarOffline(doc);

    if (await NetworkConnectivity.hasConnection()) {
      try {
        await SyncManager().sincronizarTodo();
        print('Sincronización exitosa');
      } catch (e) {
        print('Error en sincronización: $e');
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Icon(Icons.check_circle, color: Colors.green),
          content: const Text('Documento guardado y en cola de sincronización'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ).then((_) => Navigator.pop(context));
    }
  }

  void _limpiarFirma(SignatureController c) => c.clear();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conformidad de Capacitación'),
        backgroundColor: Colors.green.shade700,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Asignación
              DropdownButtonFormField<int>(
                value: _selectedAsignacionId,
                decoration: const InputDecoration(
                  labelText: 'Operador - Unidad *',
                  border: OutlineInputBorder(),
                ),
                items: _asignaciones
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(a.displayText),
                      ),
                    )
                    .toList(),
                onChanged: _cargandoAsignaciones
                    ? null
                    : (val) => setState(() => _selectedAsignacionId = val),
                validator: (val) =>
                    val == null ? 'Seleccione una asignación' : null,
              ),
              const SizedBox(height: 16),
              // Zona dropdown
              DropdownButtonFormField<String>(
                value: _zonaSeleccionada,
                decoration: const InputDecoration(
                  labelText: 'Zona *',
                  border: OutlineInputBorder(),
                ),
                items: _zonas
                    .map(
                      (z) => DropdownMenuItem(
                        value: z,
                        child: Text(z.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _zonaSeleccionada = val),
                validator: (val) => val == null ? 'Seleccione una zona' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildDatePicker()),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTimePicker()),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(),
              _buildFirmaSection(
                'Firma del operador',
                _firmaOperadorController,
              ),
              const SizedBox(height: 24),
              _buildFirmaSection('Firma del Ing. a cargo', _firmaIngController),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _guardarDocumento,
                  icon: _isLoading
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.save),
                  label: const Text('Guardar conformidad'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker() => InkWell(
    onTap: _seleccionarFecha,
    child: InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Fecha *',
        border: OutlineInputBorder(),
      ),
      child: Text(DateFormat('dd/MM/yyyy').format(_fecha)),
    ),
  );

  Widget _buildTimePicker() => InkWell(
    onTap: _seleccionarHora,
    child: InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Hora *',
        border: OutlineInputBorder(),
      ),
      child: Text(_hora.format(context)),
    ),
  );

  Widget _buildFirmaSection(String titulo, SignatureController controller) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Signature(
              controller: controller,
              backgroundColor: Colors.white,
            ),
          ),
          TextButton.icon(
            onPressed: () => _limpiarFirma(controller),
            icon: const Icon(Icons.clear),
            label: const Text('Limpiar firma'),
          ),
        ],
      );

  @override
  void dispose() {
    _firmaOperadorController.dispose();
    _firmaIngController.dispose();
    super.dispose();
  }
}

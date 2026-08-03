import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:intl/intl.dart';
import 'package:lusa_transporte/data/repositories/AsignacionRepository.dart';
import 'package:lusa_transporte/data/models/asignacion_model.dart';
import 'package:lusa_transporte/data/models/documento_mantenimiento_model.dart';
import 'package:lusa_transporte/data/repositories/documento_mantenimiento_repository.dart';
import 'package:lusa_transporte/services/sync_manager.dart';
import 'package:lusa_transporte/core/utils/network_connectivity.dart';

class MantenimientoScreen extends StatefulWidget {
  final String? qrCode;
  final String? unidadInfo;
  const MantenimientoScreen({super.key, this.qrCode, this.unidadInfo});

  @override
  State<MantenimientoScreen> createState() => _MantenimientoScreenState();
}

class _MantenimientoScreenState extends State<MantenimientoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comentariosController = TextEditingController();
  final _observacionesAdeudoController = TextEditingController();
  int _vecesAdeudo = 0;
  bool _vigente = true;
  DateTime _fecha = DateTime.now();
  TimeOfDay _hora = TimeOfDay.now();

  String? _pruebaBarras; // "SI" o "NO"
  List<String> _tecnologiasSeleccionadas = [];
  final List<String> _tecnologiasDisponibles = [
    'barras',
    'gps',
    'varilla',
    'telpo',
    'mdvr',
    'camaras',
  ];

  // Asignaciones
  List<AsignacionModel> _asignaciones = [];
  int? _selectedAsignacionId;
  bool _cargandoAsignaciones = true;

  // Zona (dropdown fijo)
  final List<String> _zonas = ['reyes', 'apaxco', 'citrus'];
  String? _zonaSeleccionada;

  // Firmas
  final SignatureController _firmaOperadorController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
  );
  final SignatureController _firmaIngController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
  );
  final SignatureController _firmaTabulacionController = SignatureController(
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
    print('Cargando asignaciones...');
    final repo = AsignacionRepository();
    try {
      final asignaciones = await repo.getAsignaciones();
      print('Asignaciones obtenidas: ${asignaciones.length}');
      setState(() {
        _asignaciones = asignaciones;
        _cargandoAsignaciones = false;
      });
    } catch (e) {
      print('Error al cargar asignaciones: $e');
      setState(() {
        _cargandoAsignaciones = false;
        _asignaciones = [];
      });
    }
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
    if (_tecnologiasSeleccionadas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione al menos una tecnología')),
      );
      return;
    }
    if (_firmaOperadorController.isEmpty ||
        _firmaIngController.isEmpty ||
        _firmaTabulacionController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todas las firmas son requeridas')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final firmaOpBytes = await _firmaOperadorController.toPngBytes();
    final firmaIngBytes = await _firmaIngController.toPngBytes();
    final firmaTabBytes = await _firmaTabulacionController.toPngBytes();

    final doc = DocumentoMantenimientoModel(
      asignacionId: _selectedAsignacionId!,
      zona: _zonaSeleccionada!,
      tecnologias: _tecnologiasSeleccionadas,
      pruebaBarras: _pruebaBarras,
      comentarios: _comentariosController.text.trim().isEmpty
          ? null
          : _comentariosController.text.trim(),
      fecha: DateFormat('yyyy-MM-dd').format(_fecha),
      hora: _hora.format(context),
      vecesAdeudo: _vecesAdeudo,
      observacionesAdeudo: _observacionesAdeudoController.text.trim().isEmpty
          ? null
          : _observacionesAdeudoController.text.trim(),
      vigente: _vigente,
      firmaOperador: base64Encode(firmaOpBytes!),
      firmaIng: base64Encode(firmaIngBytes!),
      firmaTabulacion: base64Encode(firmaTabBytes!),
    );

    final repo = DocumentoMantenimientoRepository();
    await repo.guardarOffline(doc);
    print('Documento guardado localmente con ID: ${doc.asignacionId}');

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
        title: const Text('Formato de Mantenimiento'),
        backgroundColor: Colors.orange.shade700,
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
                        child: Text(
                          a.displayText,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          maxLines: 1,
                        ),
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
              // Zona (dropdown fijo)
              DropdownButtonFormField<String>(
                value: _zonaSeleccionada,
                decoration: const InputDecoration(
                  labelText: 'Rol (Zona) *',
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
              // Tecnología (checkboxes)
              const Text('Tecnología reportada (seleccione una o varias)'),
              Wrap(
                spacing: 12,
                children: _tecnologiasDisponibles
                    .map(
                      (tec) => FilterChip(
                        label: Text(tec.toUpperCase()),
                        selected: _tecnologiasSeleccionadas.contains(tec),
                        onSelected: (selected) {
                          setState(() {
                            if (selected)
                              _tecnologiasSeleccionadas.add(tec);
                            else
                              _tecnologiasSeleccionadas.remove(tec);
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              // Prueba barras
              DropdownButtonFormField<String>(
                value: _pruebaBarras,
                decoration: const InputDecoration(
                  labelText: 'Prueba barras de conteo Optocontrol',
                ),
                items: const [
                  DropdownMenuItem(value: 'SI', child: Text('SI')),
                  DropdownMenuItem(value: 'NO', child: Text('NO')),
                ],
                onChanged: (val) => setState(() => _pruebaBarras = val),
              ),
              const SizedBox(height: 16),
              // Comentarios
              TextFormField(
                controller: _comentariosController,
                decoration: const InputDecoration(
                  labelText: 'Comentarios / Observaciones',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildDatePicker()),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTimePicker()),
                ],
              ),
              const SizedBox(height: 16),
              // Número de adeudos
              TextFormField(
                initialValue: '0',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Número de adeudos',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => _vecesAdeudo = int.tryParse(v) ?? 0,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _observacionesAdeudoController,
                decoration: const InputDecoration(
                  labelText: 'Observaciones de adeudo',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('Documento vigente'),
                value: _vigente,
                onChanged: (v) => setState(() => _vigente = v!),
              ),
              const Divider(),
              _buildFirmaSection(
                'Firma del operador',
                _firmaOperadorController,
              ),
              const SizedBox(height: 24),
              _buildFirmaSection('Firma del Ing. a cargo', _firmaIngController),
              const SizedBox(height: 24),
              _buildFirmaSection(
                'Firma de tabulación',
                _firmaTabulacionController,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _guardarDocumento,
                  icon: _isLoading
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.save),
                  label: const Text('Guardar documento'),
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
    _comentariosController.dispose();
    _observacionesAdeudoController.dispose();
    _firmaOperadorController.dispose();
    _firmaIngController.dispose();
    _firmaTabulacionController.dispose();
    super.dispose();
  }
}

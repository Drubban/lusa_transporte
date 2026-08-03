import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MovimientoScreen extends StatefulWidget {
  final String qrCode;
  final String unidadInfo;  // ← AGREGAR este parámetro

  const MovimientoScreen({
    super.key, 
    required this.qrCode,
    required this.unidadInfo,  // ← AGREGAR
  });

  @override
  State<MovimientoScreen> createState() => _MovimientoScreenState();
}

class _MovimientoScreenState extends State<MovimientoScreen> {
  String? _departamento;
  String? _tipoMovimiento;
  String _observaciones = '';
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  final List<String> _departamentos = ['taller', 'lavado', 'sistemas', 'diesel'];
  final List<String> _tiposMovimiento = ['entrada', 'salida'];

  Future<void> _guardarMovimiento() async {
    if (!_formKey.currentState!.validate()) return;
    if (_departamento == null || _tipoMovimiento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione departamento y tipo de movimiento')),
      );
      return;
    }

    setState(() => _isLoading = true);

    // TODO: Enviar a API
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() => _isLoading = false);
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Icon(Icons.check_circle, color: Colors.green, size: 48),
          content: const Text('Movimiento registrado correctamente'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context); // Volver a selección
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Movimiento'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Información de la unidad
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Unidad escaneada',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.qr_code, size: 32),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              widget.unidadInfo,  // ← USAR widget.unidadInfo
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Selección de departamento
              const Text(
                'Departamento',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _departamento,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.business),
                ),
                items: _departamentos.map((depto) {
                  return DropdownMenuItem(
                    value: depto,
                    child: Text(depto.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _departamento = value);
                },
                validator: (value) =>
                    value == null ? 'Seleccione un departamento' : null,
              ),
              const SizedBox(height: 16),

              // Tipo de movimiento
              const Text(
                'Tipo de movimiento',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'entrada', label: Text('ENTRADA'), icon: Icon(Icons.login)),
                  ButtonSegment(value: 'salida', label: Text('SALIDA'), icon: Icon(Icons.logout)),
                ],
                selected: {_tipoMovimiento ?? ''},
                onSelectionChanged: (Set<String> selection) {
                  setState(() => _tipoMovimiento = selection.first);
                },
              ),
              const SizedBox(height: 16),

              // Observaciones
              const Text(
                'Observaciones (opcional)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Ej: Revisión de motor, cambio de llanta...',
                ),
                onChanged: (value) => _observaciones = value,
              ),
              const SizedBox(height: 32),

              // Botón guardar
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _guardarMovimiento,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'Guardando...' : 'Registrar Movimiento'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
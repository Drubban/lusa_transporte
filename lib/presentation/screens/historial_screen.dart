import 'package:flutter/material.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  List<Map<String, dynamic>> _movimientos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarHistorialLocal();
  }

  Future<void> _cargarHistorialLocal() async {
    // TODO: Cargar desde SQLite local
    await Future.delayed(const Duration(seconds: 1));
    
    setState(() {
      _movimientos = [
        {
          'unidad': 'ECO-1234',
          'tipo': 'entrada',
          'fecha': '28/05/2026 08:30',
          'departamento': 'taller',
          'sincronizado': true,
        },
        {
          'unidad': 'ECO-5678',
          'tipo': 'salida',
          'fecha': '28/05/2026 09:15',
          'departamento': 'lavado',
          'sincronizado': false,
        },
      ];
      _isLoading = false;
    });
  }

  Future<void> _sincronizarPendientes() async {
    setState(() => _isLoading = true);
    
    // TODO: Sincronizar con API
    await Future.delayed(const Duration(seconds: 2));
    
    setState(() => _isLoading = false);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sincronización completada')),
    );
    _cargarHistorialLocal();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial Local'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _sincronizarPendientes,
            tooltip: 'Sincronizar pendientes',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _movimientos.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No hay movimientos registrados'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _movimientos.length,
                  itemBuilder: (context, index) {
                    final mov = _movimientos[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          mov['tipo'] == 'entrada'
                              ? Icons.login
                              : Icons.logout,
                          color: mov['tipo'] == 'entrada'
                              ? Colors.green
                              : Colors.red,
                        ),
                        title: Text('Unidad ${mov['unidad']}'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${mov['departamento']?.toUpperCase()} - ${mov['fecha']}'),
                            if (mov['sincronizado'] == false)
                              const Chip(
                                label: Text('Pendiente'),
                                backgroundColor: Colors.orange,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                          ],
                        ),
                        trailing: mov['sincronizado'] == true
                            ? const Icon(Icons.cloud_done, color: Colors.green)
                            : const Icon(Icons.cloud_off, color: Colors.red),
                      ),
                    );
                  },
                ),
    );
  }
}
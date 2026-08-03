import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transportes Lusa'),
        centerTitle: true,
        backgroundColor: Colors.blue.shade800,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // MÓDULO 1: Documento de Mantenimiento
            _buildMenuCard(
              context,
              icon: Icons.assignment,
              title: 'Documento de Mantenimiento',
              subtitle: 'Formato de servicio y análisis de equipos tecnológicos',
              color: Colors.orange,
              onTap: () {
                Navigator.pushNamed(context, '/mantenimiento');
              },
            ),
            const SizedBox(height: 16),

            // MÓDULO 2: Documento de Capacitación
            _buildMenuCard(
              context,
              icon: Icons.school,
              title: 'Conformidad de Capacitación',
              subtitle: 'Registro de capacitación del operador',
              color: Colors.green,
              onTap: () {
                Navigator.pushNamed(context, '/capacitacion');
              },
            ),
            const SizedBox(height: 16),

            // MÓDULO 3: Escáner QR (Entrada/Salida de áreas)
            _buildMenuCard(
              context,
              icon: Icons.qr_code_scanner,
              title: 'Entrada/Salida de Unidades',
              subtitle: 'Registrar movimiento en taller, lavado, sistemas o diesel',
              color: Colors.blue,
              onTap: () {
                Navigator.pushNamed(context, '/scanner');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
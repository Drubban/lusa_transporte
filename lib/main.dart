import 'package:flutter/material.dart';
import 'package:lusa_transporte/presentation/screens/login_screen.dart';
import 'package:lusa_transporte/presentation/screens/home_screen.dart';
import 'package:lusa_transporte/presentation/screens/scanner_screen.dart';
import 'package:lusa_transporte/presentation/screens/movimiento_screen.dart';
import 'package:lusa_transporte/presentation/screens/mantenimiento_screen.dart';
import 'package:lusa_transporte/presentation/screens/capacitacion_screen.dart';
import 'package:lusa_transporte/presentation/screens/historial_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Transportes Lusa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      initialRoute: '/login',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/login':
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          case '/home':
            return MaterialPageRoute(builder: (_) => const HomeScreen());
          case '/scanner':
            return MaterialPageRoute(builder: (_) => const ScannerScreen());
          case '/registro-movimiento':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (_) => MovimientoScreen(
                qrCode: args['qr'],
                unidadInfo: args['unidadInfo'],
              ),
            );
          case '/mantenimiento':
            // Desde el menú principal no tenemos QR escaneado, usamos valores por defecto
            return MaterialPageRoute(
              builder: (_) => const MantenimientoScreen(
                qrCode: 'manual',
                unidadInfo: 'Formulario manual',
              ),
            );
          case '/capacitacion':
            return MaterialPageRoute(
              builder: (_) => const CapacitacionScreen(
                qrCode: 'manual',
                unidadInfo: 'Formulario manual',
              ),
            );
          case '/historial':
            return MaterialPageRoute(builder: (_) => const HistorialScreen());
          default:
            return MaterialPageRoute(builder: (_) => const HomeScreen());
        }
      },
    );
  }
}
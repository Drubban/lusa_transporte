import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  MobileScannerController scannerController = MobileScannerController();
  bool _isProcessing = false;
  bool _torchOn = false;
  bool _isFrontCamera = false;

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final String? qrCode = capture.barcodes.first.rawValue;
    if (qrCode != null && qrCode.isNotEmpty) {
      setState(() => _isProcessing = true);
      
      // TODO: Buscar unidad por QR en la API
      final unidadInfo = 'ECO-1234 - Unidad 5';
      
      if (mounted) {
        // Navegar DIRECTAMENTE al registro de movimiento (entrada/salida)
        Navigator.pushReplacementNamed(
          context,
          '/registro-movimiento',
          arguments: {
            'qr': qrCode,
            'unidadInfo': unidadInfo,
          },
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  void _toggleTorch() {
    setState(() => _torchOn = !_torchOn);
    scannerController.toggleTorch();
  }

  void _switchCamera() {
    setState(() => _isFrontCamera = !_isFrontCamera);
    scannerController.switchCamera();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Entrada/Salida'),
        centerTitle: true,
        backgroundColor: Colors.blue.shade800,
        actions: [
          IconButton(
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: _toggleTorch,
          ),
          IconButton(
            icon: Icon(_isFrontCamera ? Icons.camera_front : Icons.camera_rear),
            onPressed: _switchCamera,
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: scannerController,
            onDetect: _onDetect,
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.all(40),
            child: const Center(
              child: Text(
                'Escanee el QR de la unidad\npara registrar ENTRADA o SALIDA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  backgroundColor: Colors.black54,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Procesando...', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, '/historial');
        },
        icon: const Icon(Icons.history),
        label: const Text('Historial'),
      ),
    );
  }

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }
}
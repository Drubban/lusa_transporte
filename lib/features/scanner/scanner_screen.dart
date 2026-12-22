import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';

/// Escanea el QR pegado en la unidad y regresa su contenido (token).
/// Pide el permiso de camara antes de abrirla y, si algo falla, explica el motivo
/// en lugar de mostrar solo el icono de error de la libreria.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.title = 'Escanear QR de la unidad'});

  final String title;

  static Future<String?> scan(BuildContext context, {String? title}) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => ScannerScreen(title: title ?? 'Escanear QR de la unidad')),
    );
  }

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

enum _PermissionState { checking, granted, denied, permanentlyDenied }

class _ScannerScreenState extends State<ScannerScreen> with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  _PermissionState _permission = _PermissionState.checking;
  bool _done = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
  }

  /// Pide el permiso de camara; si ya se nego para siempre se manda a ajustes.
  Future<void> _checkPermission() async {
    setState(() => _permission = _PermissionState.checking);
    var status = await Permission.camera.status;
    if (!status.isGranted) status = await Permission.camera.request();
    if (!mounted) return;
    setState(() {
      _permission = status.isGranted
          ? _PermissionState.granted
          : (status.isPermanentlyDenied || status.isRestricted ? _PermissionState.permanentlyDenied : _PermissionState.denied);
    });
    // La camara se inicia cuando el visor ya esta en pantalla (si no, la libreria marca error)
    if (status.isGranted) WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_starting || _done || !mounted) return;
    _starting = true;
    try {
      await _controller.start();
    } on MobileScannerException {
      // El error se muestra con errorBuilder
    } catch (_) {
      // Errores inesperados del plugin: se muestran como error generico
    } finally {
      _starting = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_permission != _PermissionState.granted) {
      // Al volver de los ajustes del sistema se revisa de nuevo el permiso
      if (state == AppLifecycleState.resumed) _checkPermission();
      return;
    }
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_start());
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        unawaited(_controller.stop());
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        _done = true;
        unawaited(_controller.stop());
        Navigator.of(context).pop(_extractToken(value));
        return;
      }
    }
  }

  /// El QR contiene el token; si algun dia se imprime como URL se toma el ultimo segmento.
  String _extractToken(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.hasScheme && uri.pathSegments.isNotEmpty) {
      return uri.queryParameters['token'] ?? uri.pathSegments.last;
    }
    return raw;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.dispose());
    super.dispose();
  }

  String _errorText(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'La app no tiene permiso para usar la camara.';
      case MobileScannerErrorCode.unsupported:
        return 'Este equipo no permite escanear codigos con la camara.';
      default:
        final detail = error.errorDetails?.message;
        return 'No se pudo abrir la camara${detail == null || detail.isEmpty ? '' : ' ($detail)'}. '
            'Cierra otras apps que la esten usando e intenta de nuevo.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 17)),
        actions: [
          if (_permission == _PermissionState.granted) ...[
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: _controller,
              builder: (context, state, _) {
                if (!state.isRunning || state.torchState == TorchState.unavailable) return const SizedBox.shrink();
                return IconButton(
                  tooltip: 'Linterna',
                  icon: Icon(state.torchState == TorchState.on ? Icons.flash_on : Icons.flash_off),
                  onPressed: () => _controller.toggleTorch(),
                );
              },
            ),
            IconButton(
              tooltip: 'Cambiar camara',
              icon: const Icon(Icons.cameraswitch_outlined),
              onPressed: () => _controller.switchCamera(),
            ),
          ],
        ],
      ),
      body: switch (_permission) {
        _PermissionState.checking => const Center(child: CircularProgressIndicator(color: Colors.white)),
        _PermissionState.denied => _Problem(
            icon: Icons.no_photography_outlined,
            text: 'Para escanear el QR la app necesita permiso para usar la camara.',
            primaryLabel: 'Dar permiso',
            onPrimary: _checkPermission,
          ),
        _PermissionState.permanentlyDenied => _Problem(
            icon: Icons.no_photography_outlined,
            text: 'El permiso de camara esta bloqueado. Abre los ajustes de la app, entra a Permisos y activa Camara.',
            primaryLabel: 'Abrir ajustes',
            onPrimary: openAppSettings,
          ),
        _PermissionState.granted => Stack(children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              // mobile_scanner 5.x pasa un tercer parametro (child) que aqui no se usa
              errorBuilder: (context, error, _) => _Problem(
                icon: Icons.videocam_off_outlined,
                text: _errorText(error),
                primaryLabel: error.errorCode == MobileScannerErrorCode.permissionDenied ? 'Abrir ajustes' : 'Reintentar',
                onPrimary: error.errorCode == MobileScannerErrorCode.permissionDenied
                    ? openAppSettings
                    : () async {
                        await _controller.stop();
                        await _start();
                      },
              ),
            ),
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.gold, width: 3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 24,
              right: 24,
              bottom: 40,
              child: Text(
                'Apunta al codigo QR de la unidad',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
      },
    );
  }
}

/// Mensaje de problema con la camara y salida alternativa (volver y buscar la unidad en la lista).
class _Problem extends StatelessWidget {
  const _Problem({required this.icon, required this.text, required this.primaryLabel, required this.onPrimary});

  final IconData icon;
  final String text;
  final String primaryLabel;
  final FutureOr<void> Function() onPrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white70, size: 56),
        const SizedBox(height: 16),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15.5, height: 1.35)),
        const SizedBox(height: 22),
        FilledButton(onPressed: () => onPrimary(), child: Text(primaryLabel)),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: Colors.white70),
          child: const Text('Volver y buscar la unidad en la lista'),
        ),
      ]),
    );
  }
}

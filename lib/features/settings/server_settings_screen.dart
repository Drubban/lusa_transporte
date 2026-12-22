import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/storage/server_settings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../services/session_service.dart';

/// Permite cambiar la direccion del servidor y probar la conexion.
class ServerSettingsScreen extends StatefulWidget {
  const ServerSettingsScreen({super.key});

  @override
  State<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends State<ServerSettingsScreen> {
  late final TextEditingController _url;
  bool _testing = false;
  String? _result;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: context.read<SessionService>().settings.serverUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final session = context.read<SessionService>();
    await session.settings.save(_url.text);
    _url.text = session.settings.serverUrl;
    setState(() {
      _testing = true;
      _result = null;
    });
    try {
      await session.api.get('/health');
      setState(() {
        _ok = true;
        _result = 'Conexion correcta con el servidor.';
      });
    } on ApiException catch (e) {
      setState(() {
        _ok = false;
        _result = e.isSignatureError ? 'El servidor responde pero rechaza la firma de la app.' : e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signs = context.watch<SessionService>().api.signsRequests;
    return Scaffold(
      appBar: AppBar(title: const Text('Servidor')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(labelText: 'Direccion del panel', hintText: 'http://100.88.212.32:5080'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Es la misma direccion con la que abres el panel web, sin /admin. Si usas otra IP agregala tambien en network_security_config.xml.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _testing ? null : _test,
          icon: const Icon(Icons.wifi_tethering),
          label: Text(_testing ? 'Probando...' : 'Guardar y probar conexion'),
        ),
        TextButton(
          onPressed: () async {
            final settings = context.read<SessionService>().settings;
            await settings.save(ServerSettings.normalize(''));
            if (mounted) setState(() => _url.text = settings.serverUrl);
          },
          child: const Text('Restaurar direccion por defecto'),
        ),
        if (_result != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: StatusBadge(_result!, color: _ok ? AppColors.green : AppColors.red, icon: _ok ? Icons.check : Icons.error_outline),
          ),
        const SizedBox(height: 24),
        DetailRow('Firma de peticiones', signs ? 'Activa' : 'Desactivada (sin APP_SIGNATURE_SECRET al compilar)'),
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../services/session_service.dart';
import '../settings/server_settings_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = context.read<SessionService>().takeNotice();
  }

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<SessionService>().login(_user.text, _password.text);
    } on ApiException catch (e) {
      setState(() => _error = e.isSignatureError
          ? 'El servidor rechazo la firma de la app. Revisa que el secreto de la app coincida con APP_SIGNATURE_SECRET.'
          : e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = context.watch<SessionService>().settings.serverUrl;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const _Brand(),
                  const SizedBox(height: 32),
                  SectionCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Text('Iniciar sesion', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      const Text('Usa tu usuario del panel o de tu departamento.', style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _user,
                        decoration: const InputDecoration(labelText: 'Usuario', prefixIcon: Icon(Icons.person_outline)),
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe tu usuario' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) => (v == null || v.isEmpty) ? 'Escribe tu contraseña' : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: AppColors.red50, borderRadius: BorderRadius.circular(10)),
                          child: Text(_error!, style: const TextStyle(color: AppColors.red)),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('Entrar'),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ServerSettingsScreen()));
                      if (mounted) setState(() {});
                    },
                    icon: const Icon(Icons.dns_outlined, size: 18),
                    label: Text('Servidor: $server', overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const Text('LUSA',
          style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, color: AppColors.blue, height: 1)),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 60, height: 5, decoration: BoxDecoration(color: AppColors.sky, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 4),
        Container(width: 40, height: 5, decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(4))),
      ]),
      const SizedBox(height: 10),
      Text(AppConfig.appName.toUpperCase(),
          style: const TextStyle(letterSpacing: 2, color: AppColors.muted, fontWeight: FontWeight.w700, fontSize: 12)),
    ]);
  }
}

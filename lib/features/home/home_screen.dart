import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/sync_badge.dart';
import '../../data/models/resumen.dart';
import '../../data/repositories/repositories.dart';
import '../../services/session_service.dart';
import '../../services/sync_service.dart';
import '../agendamientos/agendamientos_screen.dart';
import '../documentos/capacitacion_form_screen.dart';
import '../documentos/mantenimiento_form_screen.dart';
import '../inventario/inventario_screen.dart';
import '../movimientos/historial_screen.dart';
import '../movimientos/movimiento_screen.dart';
import '../revisiones/revisiones_screen.dart';
import '../rondines/rondin_screen.dart';
import '../settings/pending_screen.dart';
import '../settings/server_settings_screen.dart';

class _Module {
  const _Module(this.title, this.subtitle, this.icon, this.color, this.ability, this.builder);

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String ability;
  final WidgetBuilder builder;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Resumen? _summary;

  static final _modules = <_Module>[
    _Module('Rondín nocturno', 'Barras, Telpo y MDVR por unidad', Icons.nights_stay_outlined, AppColors.purple,
        'rondines:escribir', (_) => const RondinScreen()),
    _Module('Entrada / salida', 'Escanea el QR de la unidad', Icons.qr_code_scanner, AppColors.blue,
        'movimientos:escribir', (_) => const MovimientoScreen()),
    _Module('Revisiones optocontrol', 'Fallas pendientes y atencion', Icons.build_outlined, AppColors.gold700,
        'revisiones:escribir', (_) => const RevisionesScreen()),
    _Module('Agendamientos', 'Mantenimientos de hoy y vencidos', Icons.event_available_outlined, AppColors.green,
        'agendamientos:leer', (_) => const AgendamientosScreen()),
    _Module('Documento de mantenimiento', 'Servicio a equipos con firmas', Icons.assignment_outlined, AppColors.sky,
        'documentos:escribir', (_) => const MantenimientoFormScreen()),
    _Module('Conformidad de capacitacion', 'Capacitacion del operador', Icons.school_outlined, AppColors.green,
        'documentos:escribir', (_) => const CapacitacionFormScreen()),
    _Module('Inventario', 'Consulta de equipo y existencias', Icons.inventory_2_outlined, AppColors.ink2,
        'inventario:leer', (_) => const InventarioScreen()),
    _Module('Historial', 'Movimientos y unidades dentro', Icons.history, AppColors.blue700,
        'movimientos:escribir', (_) => const HistorialScreen()),
  ];

  @override
  void initState() {
    super.initState();
    _loadSummary();
    context.read<SyncService>().syncNow();
    // Aplica en la app los cambios de rol hechos en el panel
    context.read<SessionService>().refreshProfile();
  }

  Future<void> _loadSummary() async {
    try {
      final summary = await context.read<Repositories>().catalog.resumen();
      if (mounted) setState(() => _summary = summary);
    } catch (_) {
      // Sin conexion la pantalla de inicio sigue funcionando sin indicadores
    }
  }

  void _open(_Module module) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: module.builder));
    if (mounted) _loadSummary();
  }

  Future<void> _menu(String value) async {
    final session = context.read<SessionService>();
    switch (value) {
      case 'pendientes':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PendingScreen()));
      case 'servidor':
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ServerSettingsScreen()));
      case 'salir':
        final pending = context.read<SyncService>().pendingCount;
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cerrar sesion'),
            content: Text(pending > 0
                ? 'Tienes $pending registros sin enviar. Se enviaran cuando vuelvas a iniciar sesion con conexion.'
                : '¿Cerrar sesion en este celular?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cerrar sesion')),
            ],
          ),
        );
        if (ok == true) await session.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionService>().user;
    final modules = _modules.where((m) => user?.can(m.ability) ?? false).toList();
    final s = _summary;

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hola, ${user?.nombre.split(' ').first ?? ''}'),
          Text(user?.rolEtiqueta ?? '', style: const TextStyle(fontSize: 12.5, color: AppColors.muted, fontWeight: FontWeight.w500)),
        ]),
        actions: [
          const SyncBadge(),
          PopupMenuButton<String>(
            onSelected: _menu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pendientes', child: Text('Registros sin enviar')),
              PopupMenuItem(value: 'servidor', child: Text('Servidor')),
              PopupMenuItem(value: 'salir', child: Text('Cerrar sesion')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSummary,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (s != null) ...[
            Row(children: [
              Expanded(child: _Stat('Dentro ahora', s.dentroDepartamento, AppColors.blue)),
              const SizedBox(width: 10),
              Expanded(child: _Stat('Movimientos hoy', s.movimientosHoy, AppColors.sky)),
            ]),
            if (user?.can('resumen:leer') ?? false) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _Stat('Agendados hoy', s.agendadosHoy, AppColors.green)),
                const SizedBox(width: 10),
                Expanded(child: _Stat('Revisiones abiertas', s.revisionesAbiertas, AppColors.gold700)),
              ]),
            ],
            const SizedBox(height: 18),
          ],
          for (final module in modules)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionCard(
                onTap: () => _open(module),
                child: Row(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: module.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(module.icon, color: module.color, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(module.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(module.subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ]),
              ),
            ),
          if (modules.isEmpty)
            const EmptyState(icon: Icons.lock_outline, text: 'Tu usuario no tiene modulos habilitados en la app. Cierra sesion y vuelve a entrar.'),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      ]),
    );
  }
}

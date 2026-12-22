import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/rondin.dart';

/// Colores e iconos de cada estado (mismos tonos que el panel web).
class EquipmentStateStyle {
  EquipmentStateStyle._();

  static Color color(EquipmentState state) {
    switch (state) {
      case EquipmentState.encendido:
        return AppColors.green;
      case EquipmentState.apagado:
        return AppColors.red;
      case EquipmentState.revision:
        return AppColors.gold;
      case EquipmentState.noInstalado:
        return AppColors.ink2;
    }
  }

  static Color onColor(EquipmentState state) => state == EquipmentState.revision ? AppColors.ink : Colors.white;

  static IconData icon(EquipmentState state) {
    switch (state) {
      case EquipmentState.encendido:
        return Icons.check_circle;
      case EquipmentState.apagado:
        return Icons.cancel;
      case EquipmentState.revision:
        return Icons.build_circle;
      case EquipmentState.noInstalado:
        return Icons.remove_circle_outline;
    }
  }
}

/// Botones grandes para marcar el estado de un equipo con una mano.
class EquipmentStateSelector extends StatelessWidget {
  const EquipmentStateSelector({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
  });

  final String label;
  final EquipmentState? value;
  final ValueChanged<EquipmentState> onChanged;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    const main = [EquipmentState.encendido, EquipmentState.apagado, EquipmentState.revision];
    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: IgnorePointer(
        ignoring: !enabled,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          Row(children: [
            for (final state in main) ...[
              Expanded(child: _option(state, big: true)),
              if (state != main.last) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 8),
          _option(EquipmentState.noInstalado, big: false),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(errorText!, style: const TextStyle(color: AppColors.red, fontSize: 12.5)),
            ),
        ]),
      ),
    );
  }

  Widget _option(EquipmentState state, {required bool big}) {
    final selected = value == state;
    final color = EquipmentStateStyle.color(state);
    return Semantics(
      selected: selected,
      button: true,
      label: '$label: ${state.label}',
      child: Material(
        color: selected ? color : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? color : AppColors.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onChanged(state),
          child: SizedBox(
            height: big ? 64 : 40,
            child: Center(
              child: big
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(EquipmentStateStyle.icon(state),
                          color: selected ? EquipmentStateStyle.onColor(state) : color, size: 22),
                      const SizedBox(height: 3),
                      Text(
                        state.shortLabel,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: selected ? EquipmentStateStyle.onColor(state) : AppColors.ink2,
                        ),
                      ),
                    ])
                  : Text(
                      state.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? EquipmentStateStyle.onColor(state) : AppColors.muted,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

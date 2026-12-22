import 'json_utils.dart';
import 'unidad.dart';

/// Quien trae la unidad o recibe la capacitacion (se elige aparte de la unidad).
enum PersonaTipo {
  operador('operador', 'Operador registrado'),
  nuevoIngreso('nuevo_ingreso', 'Nuevo ingreso'),
  posturero('posturero', 'Posturero'),
  prospecto('prospecto', 'Prospecto');

  const PersonaTipo(this.value, this.label);

  final String value;
  final String label;
}

class PersonaSelection {
  const PersonaSelection({this.tipo = PersonaTipo.operador, this.operador, this.nombre = '', this.clave = ''});

  final PersonaTipo tipo;
  final Operador? operador;
  final String nombre;
  final String clave;

  PersonaSelection copyWith({PersonaTipo? tipo, Operador? operador, bool clearOperador = false, String? nombre, String? clave}) =>
      PersonaSelection(
        tipo: tipo ?? this.tipo,
        operador: clearOperador ? null : (operador ?? this.operador),
        nombre: nombre ?? this.nombre,
        clave: clave ?? this.clave,
      );

  /// Mensaje de error si falta algo; null si esta completa.
  String? validate() {
    if (tipo == PersonaTipo.operador) {
      return operador == null ? 'Selecciona al operador.' : null;
    }
    if (nombre.trim().isEmpty) return 'Escribe el nombre de la persona.';
    if (tipo == PersonaTipo.nuevoIngreso && clave.trim().isEmpty) return 'Escribe la clave del operador de nuevo ingreso.';
    return null;
  }

  Map<String, dynamic> toPayload() => {
        'persona_tipo': tipo.value,
        if (tipo == PersonaTipo.operador) 'operador_id': operador?.id,
        if (tipo != PersonaTipo.operador) 'persona_nombre': nombre.trim(),
        if (tipo != PersonaTipo.operador && clave.trim().isNotEmpty) 'persona_clave': clave.trim(),
      };
}

/// Ajustes y revisiones de adeudo del operador (se muestra al elegirlo).
class HistorialOperador {
  HistorialOperador({
    required this.ajustes,
    required this.ajustesMonto,
    required this.ajustesUltimos90,
    required this.revisionesAdeudo,
    this.ultimoAjuste,
    this.ultimaRevisionAdeudo,
  });

  final int ajustes;
  final double ajustesMonto;
  final int ajustesUltimos90;
  final int revisionesAdeudo;
  final String? ultimoAjuste;
  final String? ultimaRevisionAdeudo;

  factory HistorialOperador.fromJson(Map<String, dynamic> json) => HistorialOperador(
        ajustes: jInt(json['ajustes']),
        ajustesMonto: jDouble(json['ajustes_monto']) ?? 0,
        ajustesUltimos90: jInt(json['ajustes_ultimos_90']),
        revisionesAdeudo: jInt(json['revisiones_adeudo']),
        ultimoAjuste: jStr(json['ultimo_ajuste']),
        ultimaRevisionAdeudo: jStr(json['ultima_revision_adeudo']),
      );
}

import 'json_utils.dart';
import 'unidad.dart';

/// Estado de un equipo durante el rondin (mismos valores que el servidor).
enum EquipmentState {
  encendido('encendido', 'Encendido'),
  apagado('apagado', 'Apagado'),
  revision('revision', 'Programar revisión'),
  noInstalado('no_instalado', 'No instalado');

  const EquipmentState(this.value, this.label);

  final String value;
  final String label;

  String get shortLabel {
    switch (this) {
      case EquipmentState.revision:
        return 'Revisión';
      case EquipmentState.noInstalado:
        return 'N/A';
      default:
        return label;
    }
  }

  static EquipmentState? parse(String? value) {
    for (final state in EquipmentState.values) {
      if (state.value == value) return state;
    }
    return null;
  }
}

/// Equipos que se revisan en el rondin: clave de la API => etiqueta.
const Map<String, String> rondinEquipments = {
  'barras': 'Barras',
  'telpo': 'Telpo',
  'mdvr': 'MDVR / Cámaras',
};

class Rondin {
  Rondin({
    required this.id,
    required this.uuid,
    required this.fecha,
    required this.hora,
    required this.sinBateria,
    required this.states,
    this.observaciones,
    this.tieneFoto = false,
    this.tieneFalla = false,
    this.unidad,
    this.pendiente = false,
    this.unidadTexto,
  });

  final String id;
  final String uuid;
  final String fecha;
  final String hora;
  final bool sinBateria;
  final Map<String, EquipmentState?> states;
  final String? observaciones;
  final bool tieneFoto;
  final bool tieneFalla;
  final Unidad? unidad;

  /// Guardado en el celular y aun no enviado al servidor.
  final bool pendiente;

  /// Texto de la unidad para registros pendientes (puede venir solo del QR).
  final String? unidadTexto;

  String get unidadVisible => unidad?.numeroEconomico ?? unidadTexto ?? 'Unidad';

  factory Rondin.fromJson(Map<String, dynamic> json) {
    final unidad = jMap(json['unidad']);
    return Rondin(
      id: jStrOr(json['id']),
      uuid: jStrOr(json['uuid']),
      fecha: jStrOr(json['fecha']),
      hora: jStrOr(json['hora']),
      sinBateria: jBool(json['sin_bateria']),
      states: {for (final key in rondinEquipments.keys) key: EquipmentState.parse(jStr(json[key]))},
      observaciones: jStr(json['observaciones']),
      tieneFoto: jBool(json['tiene_foto']),
      tieneFalla: jBool(json['tiene_falla']),
      unidad: unidad == null ? null : Unidad.fromJson(unidad),
    );
  }

  /// Registro local pendiente reconstruido desde el payload de la cola.
  factory Rondin.fromPending(Map<String, dynamic> payload, String label) {
    final sinBateria = jBool(payload['sin_bateria']);
    final states = {for (final key in rondinEquipments.keys) key: EquipmentState.parse(jStr(payload[key]))};
    final failure = sinBateria || states.values.any((s) => s == EquipmentState.apagado || s == EquipmentState.revision);
    return Rondin(
      id: '',
      uuid: jStrOr(payload['uuid']),
      fecha: jStrOr(payload['fecha']),
      hora: jStrOr(payload['hora']),
      sinBateria: sinBateria,
      states: states,
      observaciones: jStr(payload['observaciones']),
      tieneFoto: (payload['foto_base64'] ?? '').toString().isNotEmpty,
      tieneFalla: failure,
      pendiente: true,
      unidadTexto: label,
    );
  }
}

/// Resumen del dia que devuelve GET /rondines.
class RondinResumen {
  RondinResumen({
    required this.fecha,
    required this.total,
    required this.unidadesDistintas,
    required this.sinBateria,
    required this.conFalla,
    this.primera,
    this.ultima,
    this.equipos = const {},
  });

  final String fecha;
  final int total;
  final int unidadesDistintas;
  final int sinBateria;
  final int conFalla;
  final String? primera;
  final String? ultima;

  /// equipo => {estado => cantidad}
  final Map<String, Map<String, int>> equipos;

  int get todoEncendido => total - conFalla;

  factory RondinResumen.fromJson(Map<String, dynamic> json) {
    final equipos = <String, Map<String, int>>{};
    final raw = jMap(json['equipos']) ?? const {};
    raw.forEach((key, value) {
      final map = jMap(value) ?? const {};
      equipos[key] = {
        for (final state in EquipmentState.values) state.value: jInt(map[state.value]),
      };
    });
    return RondinResumen(
      fecha: jStrOr(json['fecha']),
      total: jInt(json['total']),
      unidadesDistintas: jInt(json['unidades_distintas']),
      sinBateria: jInt(json['sin_bateria']),
      conFalla: jInt(json['con_falla']),
      primera: jStr(json['primera']),
      ultima: jStr(json['ultima']),
      equipos: equipos,
    );
  }

  static RondinResumen empty(String fecha) =>
      RondinResumen(fecha: fecha, total: 0, unidadesDistintas: 0, sinBateria: 0, conFalla: 0);
}

import 'json_utils.dart';

class Operador {
  Operador({required this.id, required this.clave, required this.nombre});

  final String id;
  final String clave;
  final String nombre;

  factory Operador.fromJson(Map<String, dynamic> json) => Operador(
        id: jStrOr(json['id']),
        clave: jStrOr(json['clave']),
        nombre: jStrOr(json['nombre']),
      );

  Map<String, dynamic> toJson() => {'id': id, 'clave': clave, 'nombre': nombre};
}

class Unidad {
  Unidad({
    required this.id,
    required this.numeroEconomico,
    this.nombre,
    this.zona,
    this.operador,
    this.tecnologias = const [],
    this.activo = true,
  });

  final String id;
  final String numeroEconomico;
  final String? nombre;
  final String? zona;
  final Operador? operador;
  final List<String> tecnologias;
  final bool activo;

  String get etiqueta => (nombre == null || nombre!.isEmpty) ? numeroEconomico : '$numeroEconomico - $nombre';

  String get zonaVisible {
    final z = zona ?? '';
    return z.isEmpty ? '' : z[0].toUpperCase() + z.substring(1);
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return numeroEconomico.toLowerCase().contains(q) ||
        (nombre ?? '').toLowerCase().contains(q) ||
        (operador?.nombre ?? '').toLowerCase().contains(q);
  }

  factory Unidad.fromJson(Map<String, dynamic> json) {
    final op = jMap(json['operador']);
    return Unidad(
      id: jStrOr(json['id']),
      numeroEconomico: jStrOr(json['numero_economico']),
      nombre: jStr(json['nombre']),
      zona: jStr(json['zona']),
      operador: op == null ? null : Operador.fromJson(op),
      tecnologias: (json['tecnologias'] is List) ? (json['tecnologias'] as List).map((e) => e.toString()).toList() : const [],
      activo: json['activo'] == null ? true : jBool(json['activo']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'numero_economico': numeroEconomico,
        'nombre': nombre,
        'zona': zona,
        'operador': operador?.toJson(),
        'tecnologias': tecnologias,
        'activo': activo,
      };
}

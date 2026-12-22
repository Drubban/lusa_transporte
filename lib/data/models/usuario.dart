import 'json_utils.dart';

class Departamento {
  Departamento({required this.id, required this.nombre, this.color, this.icono});

  final String id;
  final String nombre;
  final String? color;
  final String? icono;

  factory Departamento.fromJson(Map<String, dynamic> json) => Departamento(
        id: jStrOr(json['id']),
        nombre: jStrOr(json['nombre']),
        color: jStr(json['color']),
        icono: jStr(json['icono']),
      );

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre, 'color': color, 'icono': icono};
}

class Usuario {
  Usuario({
    required this.id,
    required this.nombreUsuario,
    required this.nombre,
    required this.rol,
    required this.habilidades,
    this.departamento,
    this.puedeGenerarDocumentos = false,
  });

  final String id;
  final String nombreUsuario;
  final String nombre;
  final String rol;
  final Departamento? departamento;
  final bool puedeGenerarDocumentos;

  /// Permisos del token emitido por el servidor (abilities de Sanctum).
  final List<String> habilidades;

  bool can(String ability) => habilidades.contains(ability);

  /// Admin y Sistemas usan toda la app; un departamento solo entradas y salidas.
  bool get isPanelUser => rol == 'admin' || rol == 'sistemas';

  String get rolEtiqueta {
    switch (rol) {
      case 'admin':
        return 'Administrador';
      case 'sistemas':
        return 'Sistemas';
      default:
        final name = departamento?.nombre ?? 'Departamento';
        return name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);
    }
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final dep = jMap(json['departamento']);
    return Usuario(
      id: jStrOr(json['id']),
      nombreUsuario: jStrOr(json['nombre_usuario']),
      nombre: jStrOr(json['nombre'], jStrOr(json['nombre_usuario'])),
      rol: jStrOr(json['rol'], 'departamento'),
      departamento: dep == null ? null : Departamento.fromJson(dep),
      puedeGenerarDocumentos: jBool(json['puede_generar_documentos']),
      habilidades: (json['habilidades'] is List)
          ? (json['habilidades'] as List).map((e) => e.toString()).toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre_usuario': nombreUsuario,
        'nombre': nombre,
        'rol': rol,
        'departamento': departamento?.toJson(),
        'puede_generar_documentos': puedeGenerarDocumentos,
        'habilidades': habilidades,
      };
}

class UnidadModel {
  final int id;
  final String numeroEconomico;
  final String? nombreUnidad;
  final String codigoQr;
  final bool activo;

  UnidadModel({
    required this.id,
    required this.numeroEconomico,
    this.nombreUnidad,
    required this.codigoQr,
    required this.activo,
  });

  factory UnidadModel.fromJson(Map<String, dynamic> json) {
    return UnidadModel(
      id: json['id'],
      numeroEconomico: json['numero_economico'],
      nombreUnidad: json['nombre_unidad'],
      codigoQr: json['codigo_qr'],
      activo: json['activo'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numero_economico': numeroEconomico,
      'nombre_unidad': nombreUnidad,
      'codigo_qr': codigoQr,
      'activo': activo,
    };
  }
}
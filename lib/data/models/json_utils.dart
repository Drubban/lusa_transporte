/// Lectura tolerante de JSON: la API puede devolver numeros como texto o nulos.
String? jStr(dynamic value) => value?.toString();

String jStrOr(dynamic value, [String fallback = '']) => value?.toString() ?? fallback;

int jInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double? jDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

bool jBool(dynamic value) => value == true || value == 1 || value == '1' || value == 'true';

Map<String, dynamic>? jMap(dynamic value) => value is Map ? Map<String, dynamic>.from(value) : null;

List<Map<String, dynamic>> jList(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

/// Las colecciones de Laravel llegan como {"data": [...]}.
List<Map<String, dynamic>> jData(dynamic body) => body is Map ? jList(body['data']) : jList(body);

/// Pares clave => etiqueta (catalogos de estados, dispositivos, motivos).
Map<String, String> jOptions(dynamic value) {
  if (value is! Map) return const {};
  return value.map((key, label) => MapEntry(key.toString(), label.toString()));
}

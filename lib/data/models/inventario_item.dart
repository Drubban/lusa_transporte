import 'json_utils.dart';

class InventarioItem {
  InventarioItem(this.raw);

  /// Se conserva el JSON completo para mostrar todos los campos en el detalle.
  final Map<String, dynamic> raw;

  String get id => jStrOr(raw['id']);
  String get nombre => jStrOr(raw['nombre'], 'Articulo');
  String get categoria => jStrOr(raw['categoria_etiqueta'], jStrOr(raw['categoria']));
  String? get folio => jStr(raw['clave_inventario']) ?? jStr(raw['folio_inventario']);
  String? get estado => jStr(raw['estado_etiqueta']);
  int get cantidad => jInt(raw['cantidad']);
  int get stock => jInt(raw['stock']);
  int get entregado => jInt(raw['entregado']);
  String get marcaModelo => [jStr(raw['marca']), jStr(raw['modelo'])].whereType<String>().where((e) => e.isNotEmpty).join(' ');
  String? get responsable => jStr(raw['nombre_recibe']);
  String? get sede => jStr(raw['sede']);

  /// Campos del detalle en el orden en que se muestran.
  List<MapEntry<String, String>> get detalle {
    const labels = {
      'clave_inventario': 'Clave',
      'estado_etiqueta': 'Estado',
      'folio_inventario': 'No. inventario',
      'categoria_etiqueta': 'Categoria',
      'marca': 'Marca',
      'modelo': 'Modelo',
      'numero_serie': 'Numero de serie',
      'imei': 'IMEI',
      'sim': 'SIM',
      'telefono': 'Telefono',
      'mac': 'MAC',
      'cantidad': 'Cantidad',
      'unidad_medida': 'Unidad de medida',
      'stock': 'En almacen',
      'entregado': 'Entregado',
      'nombre_recibe': 'Responsable',
      'clave_empleado': 'Clave de empleado',
      'puesto': 'Puesto',
      'departamento': 'Departamento',
      'area': 'Area',
      'sede': 'Sede',
      'ubicacion': 'Ubicacion fisica',
      'fecha_entrega': 'Fecha de entrega',
      'observaciones': 'Observaciones',
    };
    final out = <MapEntry<String, String>>[];
    labels.forEach((key, label) {
      final value = jStr(raw[key]);
      if (value != null && value.isNotEmpty) out.add(MapEntry(label, value));
    });
    return out;
  }

  factory InventarioItem.fromJson(Map<String, dynamic> json) => InventarioItem(json);
}

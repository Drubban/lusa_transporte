import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lusa_transporte/core/network/request_signer.dart';
import 'package:lusa_transporte/core/storage/server_settings.dart';
import 'package:lusa_transporte/data/models/rondin.dart';

void main() {
  test('normaliza la direccion del servidor', () {
    expect(ServerSettings.normalize('100.88.212.32:5080'), 'http://100.88.212.32:5080');
    expect(ServerSettings.normalize('http://100.88.212.32:5080/api/'), 'http://100.88.212.32:5080');
  });

  test('la firma sigue el formato del middleware del servidor', () {
    final headers = RequestSigner('secreto').headers(method: 'post', path: '/api/rondines', body: '{"a":1}');
    final message = [
      'POST',
      '/api/rondines',
      headers['X-App-Timestamp'],
      headers['X-App-Nonce'],
      sha256.convert(utf8.encode('{"a":1}')).toString(),
    ].join('\n');
    final expected = Hmac(sha256, utf8.encode('secreto')).convert(utf8.encode(message)).toString();
    expect(headers['X-App-Signature'], expected);
    expect(RegExp(r'^[A-Za-z0-9\-]{16,64}$').hasMatch(headers['X-App-Nonce']!), isTrue);
  });

  test('lee un rondin de la API', () {
    final rondin = Rondin.fromJson({
      'id': 'abc',
      'uuid': 'u',
      'fecha': '2026-12-06',
      'hora': '02:15',
      'sin_bateria': false,
      'barras': 'encendido',
      'telpo': 'revision',
      'mdvr': 'no_instalado',
      'unidad': {'id': 'x', 'numero_economico': '1030', 'zona': 'reyes'},
    });
    expect(rondin.states['telpo'], EquipmentState.revision);
    expect(rondin.unidad?.zonaVisible, 'Reyes');
  });
}

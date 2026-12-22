import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

/// Firma HMAC que valida el middleware VerificarFirmaApp del servidor:
/// hex(HMAC_SHA256(secreto, METODO\nRUTA\nTIMESTAMP\nNONCE\nSHA256(cuerpo)))
class RequestSigner {
  RequestSigner(this._secret);

  final String _secret;
  static const _uuid = Uuid();

  bool get enabled => _secret.isNotEmpty;

  Map<String, String> headers({
    required String method,
    required String path,
    required String body,
  }) {
    final timestamp = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
    final nonce = _uuid.v4();
    final bodyHash = sha256.convert(utf8.encode(body)).toString();
    final message = [method.toUpperCase(), path, timestamp, nonce, bodyHash].join('\n');
    final signature = Hmac(sha256, utf8.encode(_secret)).convert(utf8.encode(message)).toString();

    return {
      'X-App-Timestamp': timestamp,
      'X-App-Nonce': nonce,
      'X-App-Signature': signature,
    };
  }
}

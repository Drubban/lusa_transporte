import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import '../theme/app_colors.dart';

/// Recuadro de firma con el dedo. Exporta PNG en base64 (formato que valida el servidor).
class SignatureField extends StatefulWidget {
  const SignatureField({super.key, required this.label, required this.controller});

  final String label;
  final SignatureController controller;

  /// Firma como data URI o null si esta vacia.
  static Future<String?> export(SignatureController controller) async {
    if (controller.isEmpty) return null;
    final bytes = await controller.toPngBytes();
    if (bytes == null) return null;
    return 'data:image/png;base64,${base64Encode(bytes)}';
  }

  static SignatureController newController() => SignatureController(
        penStrokeWidth: 2.6,
        penColor: AppColors.ink,
        exportBackgroundColor: Colors.white,
      );

  @override
  State<SignatureField> createState() => _SignatureFieldState();
}

class _SignatureFieldState extends State<SignatureField> {
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w600))),
        TextButton(onPressed: () => setState(widget.controller.clear), child: const Text('Limpiar')),
      ]),
      Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        clipBehavior: Clip.antiAlias,
        child: Signature(controller: widget.controller, height: 150, backgroundColor: Colors.white),
      ),
    ]);
  }
}

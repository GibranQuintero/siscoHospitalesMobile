import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> abrirSiPuede(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  final abrio = uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!abrio && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el enlace.')));
  }
}

/// Ruta en auto desde el hospital asignado hasta donde está el paciente.
String rutaHasta({required String destino, String origen = ''}) {
  final punto = destino.trim();
  if (punto.isEmpty) return '';
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': punto,
    'travelmode': 'driving',
    if (origen.trim().isNotEmpty) 'origin': origen.trim(),
  }).toString();
}

String enlaceTelefono(String numero) {
  final limpio = numero.replaceAll(RegExp(r'[^\d+]'), '');
  return 'tel:$limpio';
}

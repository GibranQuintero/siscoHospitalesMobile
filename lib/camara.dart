import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

const _canal = MethodChannel('sisco/permisos');

/// El aviso de la cámara se muestra con este navegador: el de la app queda por encima del builder.
final navegadorSisco = GlobalKey<NavigatorState>();

Future<void> _turno = Future<void>.value();

const _alEntrar = <String>[
  'android.permission.POST_NOTIFICATIONS',
  'android.permission.ACCESS_COARSE_LOCATION',
  'android.permission.ACCESS_FINE_LOCATION',
];

Future<Map<String, bool>> _pedirNativos(List<String> permisos) {
  final previo = _turno;
  final resultado = Completer<Map<String, bool>>();
  _turno = resultado.future.then((_) {}, onError: (_) {});
  () async {
    try {
      await previo;
    } catch (_) {}
    try {
      final crudo = await _canal.invokeMapMethod<String, bool>('pedir', permisos);
      resultado.complete(crudo ?? const {});
    } on MissingPluginException {
      resultado.complete(await _pedirRespaldo(permisos));
    } on PlatformException {
      resultado.complete(const {});
    }
  }();
  return resultado.future;
}

Future<Map<String, bool>> _pedirRespaldo(List<String> permisos) async {
  final respuesta = <String, bool>{};
  for (final permiso in permisos) {
    final plugin = _equivalente(permiso);
    if (plugin == null) continue;
    try {
      final estado = await plugin.request();
      respuesta[permiso] = estado.isGranted;
    } catch (_) {}
  }
  return respuesta;
}

Permission? _equivalente(String permiso) {
  switch (permiso) {
    case 'android.permission.CAMERA':
      return Permission.camera;
    case 'android.permission.ACCESS_FINE_LOCATION':
    case 'android.permission.ACCESS_COARSE_LOCATION':
      return Permission.locationWhenInUse;
    case 'android.permission.POST_NOTIFICATIONS':
      return Permission.notification;
    default:
      return null;
  }
}

Future<String> _pedirCamaraNativa() {
  final previo = _turno;
  final resultado = Completer<String>();
  _turno = resultado.future.then((_) {}, onError: (_) {});
  () async {
    try {
      await previo;
    } catch (_) {}
    try {
      final estado = await _canal.invokeMethod<String>('pedirCamara');
      resultado.complete(estado ?? 'denegado');
    } on MissingPluginException {
      resultado.complete(await _pedirCamaraRespaldo());
    } on PlatformException {
      resultado.complete('denegado');
    }
  }();
  return resultado.future;
}

Future<String> _pedirCamaraRespaldo() async {
  try {
    final estado = await Permission.camera.request();
    if (estado.isGranted) return 'concedido';
    if (estado.isPermanentlyDenied) return 'bloqueado';
    return 'denegado';
  } catch (_) {
    return 'denegado';
  }
}

class LectorQrNoDisponible implements Exception {}

/// Abre el lector de QR del teléfono y devuelve el texto del código.
/// Null si la persona cerró el lector. Lanza [LectorQrNoDisponible] si el teléfono no lo tiene.
Future<String?> leerQrConLector() async {
  try {
    return await _canal.invokeMethod<String>('leerQr');
  } on MissingPluginException {
    throw LectorQrNoDisponible();
  } on PlatformException catch (error) {
    if (error.code == 'sin_lector') throw LectorQrNoDisponible();
    return null;
  }
}

/// Abre la aplicación de cámara del teléfono y devuelve la foto, si se tomó.
Future<String?> tomarFotoConCamara() async {
  try {
    return await _canal.invokeMethod<String>('tomarFoto');
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

Future<void> _abrirAjustes() async {
  try {
    await _canal.invokeMethod<bool>('ajustes');
  } on MissingPluginException {
    await openAppSettings();
  }
}

/// Pide notificaciones y ubicación, y después la cámara en su propio aviso.
Future<void> pedirPermisosDelTelefono(BuildContext context) async {
  await _pedirNativos(_alEntrar);
  if (!context.mounted) return;
  await asegurarCamara(context);
}

/// Pide solo la cámara al sistema. Si el teléfono ya la bloqueó, abre los ajustes.
Future<bool> asegurarCamara(BuildContext context) async {
  final estado = await _pedirCamaraNativa();
  if (estado == 'concedido') return true;
  if (estado != 'bloqueado') return false;
  final dialogo = navegadorSisco.currentContext ?? context;
  if (!dialogo.mounted || Navigator.maybeOf(dialogo) == null) return false;
  final abrir = await showDialog<bool>(
    context: dialogo,
    builder: (context) => AlertDialog(
      title: const Text('Activa la cámara'),
      content: const Text('El teléfono no muestra el aviso de la cámara. En Ajustes, abre Permisos y enciende Cámara. Después vuelve y pulsa Reintentar.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ahora no')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Abrir ajustes')),
      ],
    ),
  );
  if (abrir == true) await _abrirAjustes();
  return false;
}

class PermisosDelTelefono extends StatefulWidget {
  const PermisosDelTelefono({super.key, required this.activo, required this.child});

  final bool activo;
  final Widget child;

  @override
  State<PermisosDelTelefono> createState() => _PermisosDelTelefonoState();
}

class _PermisosDelTelefonoState extends State<PermisosDelTelefono> {
  var _pedido = false;

  @override
  void initState() {
    super.initState();
    _programar();
  }

  @override
  void didUpdateWidget(PermisosDelTelefono oldWidget) {
    super.didUpdateWidget(oldWidget);
    _programar();
  }

  void _programar() {
    if (!widget.activo || _pedido) return;
    _pedido = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) pedirPermisosDelTelefono(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

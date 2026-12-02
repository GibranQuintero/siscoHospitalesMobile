import 'package:flutter/material.dart';

import 'camara.dart';
import 'screens/login_screen.dart';
import 'screens/modulos_screen.dart';
import 'screens/shell_screen.dart';
import 'services/huella.dart';
import 'services/sesion.dart';
import 'state/consultorio_store.dart';
import 'theme/sisco_theme.dart';

const demostracionCompilada = bool.fromEnvironment('DEMO');

void main() {
  runApp(SiscoApp(demostracion: demostracionCompilada));
}

class SiscoApp extends StatefulWidget {
  const SiscoApp({super.key, this.autoCargar = true, this.omitirLogin = false, this.demostracion = false});

  final bool autoCargar;
  final bool omitirLogin;
  final bool demostracion;

  @override
  State<SiscoApp> createState() => _SiscoAppState();
}

class _SiscoAppState extends State<SiscoApp> {
  late final ConsultorioStore _store;
  var _revisado = false;
  var _conHuella = false;

  @override
  void initState() {
    super.initState();
    _store = ConsultorioStore(cargando: false);
    _store.demostracion = widget.demostracion;
    _store.addListener(_alCambiar);
    _store.listo = true;
    if (widget.omitirLogin && widget.autoCargar && !widget.demostracion) {
      _store.cargar();
    }
    _puerta();
  }

  Future<void> _puerta() async {
    if (widget.demostracion || widget.omitirLogin) {
      if (mounted) setState(() => _revisado = true);
      return;
    }
    final sesion = await Sesion.leer();
    final huella = await Huella.activa();
    if (!mounted) return;
    setState(() {
      _conHuella = sesion != null && huella;
      _revisado = true;
    });
  }

  void _alCambiar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_alCambiar);
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entro = widget.omitirLogin || _store.sesion != null;
    return ConsultorioScope(
      store: _store,
      child: MaterialApp(
        navigatorKey: navegadorSisco,
        title: nombreAplicacion,
        debugShowCheckedModeBanner: false,
        theme: siscoTheme(),
        builder: (context, child) => PermisosDelTelefono(
          activo: !widget.demostracion && entro && _revisado && !_conHuella,
          child: child ?? const SizedBox.shrink(),
        ),
        home: !_store.listo || !_revisado
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : _conHuella
                ? PantallaHuella(
                    onListo: () => setState(() => _conHuella = false),
                    onContrasena: () => setState(() => _conHuella = false),
                  )
                : !entro
                    ? const LoginScreen()
                    : _store.modulo == null
                        ? const ModulosScreen()
                        : const ShellScreen(),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/huella.dart';
import '../services/lectura_qr.dart';
import '../services/notificaciones.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import 'admin_inicio_screen.dart';
import 'ambulancias_screen.dart';
import 'callcenter_screen.dart';
import 'cirugias_screen.dart';
import 'reserva_screen.dart';
import 'agenda_screen.dart';
import 'farmacia_screen.dart';
import 'hospitales_screen.dart';
import 'inicio_screen.dart';
import 'laboratorio_screen.dart';
import 'lector_qr_screen.dart';
import 'medicos_screen.dart';
import 'paciente_home_screen.dart';
import 'pacientes_screen.dart';
import 'recepcion_inicio_screen.dart';
import 'recepcion_llegadas_screen.dart';
import 'wallet_screen.dart';

class _BarraUnica extends StatelessWidget {
  const _BarraUnica({required this.destino});

  final NavigationDestination destino;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xF2FFFFFF),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconTheme(data: const IconThemeData(color: azul, size: 24), child: destino.selectedIcon ?? destino.icon),
              const SizedBox(height: 4),
              Text(destino.label, style: const TextStyle(color: azul, fontSize: 11, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> with WidgetsBindingObserver {
  var _indice = 0;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reloj = Timer.periodic(const Duration(seconds: 45), (_) {
      if (!mounted) return;
      final store = ConsultorioScope.of(context);
      if (store.demostracion || store.cargando || store.sesion == null) return;
      store.cargar();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _ofrecerHuella());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reloj?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final store = ConsultorioScope.of(context);
    if (store.demostracion || store.cargando || store.sesion == null) return;
    store.cargar();
  }

  Future<void> _ofrecerHuella() async {
    if (!mounted) return;
    if (ConsultorioScope.of(context).demostracion) return;
    if (!await Huella.puede() || await Huella.activa()) return;
    final prefs = await Huella.yaPreguntada();
    if (prefs || !mounted) return;
    await Huella.marcarPreguntada();
    if (!mounted) return;
    final si = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Entrar con huella'),
        content: const Text('La próxima vez puedes abrir SISCO con tu huella o Face ID, sin escribir la contraseña.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexto, false), child: const Text('Ahora no')),
          FilledButton(onPressed: () => Navigator.pop(contexto, true), child: const Text('Activar')),
        ],
      ),
    );
    if (si == true && await Huella.confirmar()) {
      await Huella.activar(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final modulo = store.modulo ?? ModuloApp.doctor;
    final pantallas = _pantallas(modulo);
    final destinos = _destinos(modulo);
    final indice = _indice.clamp(0, pantallas.length - 1);

    return Scaffold(
      appBar: BarraGradiente(
        titulo: tituloModulo(modulo),
        actions: [
          if (_leeQr(modulo))
            BotonEncabezado(
              tooltip: 'Leer código',
              icono: Icons.qr_code_scanner,
              onPressed: _leerCodigo,
            ),
          BotonEncabezado(
            tooltip: 'Cambiar módulo',
            icono: Icons.grid_view_rounded,
            onPressed: store.quitarModulo,
          ),
          if (!store.demostracion)
            BotonEncabezado(
              tooltip: 'Recargar',
              icono: Icons.refresh,
              onPressed: store.cargando ? null : () => store.cargar(),
            ),
          BotonEncabezado(
            tooltip: 'Salir',
            icono: Icons.logout,
            onPressed: store.salir,
          ),
        ],
      ),
      body: Column(
        children: [
          if (store.cargando) const LinearProgressIndicator(minHeight: 2, color: cian, backgroundColor: encabezado),
          if (store.citasNuevas.isNotEmpty) _Avisos(avisos: store.citasNuevas, onCerrar: store.cerrarAvisos),
          Expanded(child: IndexedStack(index: indice, children: pantallas)),
        ],
      ),
      bottomNavigationBar: destinos.length < 2
          ? _BarraUnica(destino: destinos.first)
          : NavigationBar(
              selectedIndex: indice,
              onDestinationSelected: (valor) => setState(() => _indice = valor),
              destinations: destinos,
            ),
    );
  }

  bool _leeQr(ModuloApp modulo) {
    switch (modulo) {
      case ModuloApp.doctor:
      case ModuloApp.farmacia:
      case ModuloApp.laboratorio:
      case ModuloApp.recepcion:
      case ModuloApp.admin:
      case ModuloApp.callcenter:
        return true;
      case ModuloApp.paciente:
      case ModuloApp.ambulancias:
      case ModuloApp.cirugia:
        return false;
    }
  }

  Future<void> _leerCodigo() async {
    final crudo = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const LectorQrScreen()));
    if (crudo == null || !mounted) return;
    final store = ConsultorioScope.of(context);
    final hallazgo = interpretarCodigo(crudo, pacientes: store.pacientes, consultas: store.consultas);
    if (!mounted) return;
    await aplicarLectura(context, store, hallazgo);
  }

  List<Widget> _pantallas(ModuloApp modulo) {
    switch (modulo) {
      case ModuloApp.paciente:
        return [
          PacienteHomeScreen(onWallet: () => setState(() => _indice = 1)),
          const WalletScreen(),
        ];
      case ModuloApp.doctor:
        return [
          InicioScreen(onVerAgenda: () => setState(() => _indice = 1)),
          const AgendaScreen(),
          const PacientesScreen(),
        ];
      case ModuloApp.recepcion:
        return [
          RecepcionInicioScreen(onVerLlegadas: () => setState(() => _indice = 1)),
          const RecepcionLlegadasScreen(),
        ];
      case ModuloApp.admin:
        return [
          AdminInicioScreen(
            onMedicos: () => setState(() => _indice = 1),
            onHospitales: () => setState(() => _indice = 2),
          ),
          const MedicosScreen(),
          const HospitalesScreen(),
        ];
      case ModuloApp.farmacia:
        return const [FarmaciaScreen()];
      case ModuloApp.laboratorio:
        return const [LaboratorioScreen()];
      case ModuloApp.ambulancias:
        return const [AmbulanciasScreen()];
      case ModuloApp.cirugia:
        return const [CirugiasScreen()];
      case ModuloApp.callcenter:
        return const [CallCenterScreen(), ReservaScreen()];
    }
  }

  List<NavigationDestination> _destinos(ModuloApp modulo) {
    switch (modulo) {
      case ModuloApp.paciente:
        return const [
          NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Mis citas'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
        ];
      case ModuloApp.doctor:
        return const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Agenda'),
          NavigationDestination(icon: Icon(Icons.folder_shared_outlined), selectedIcon: Icon(Icons.folder_shared), label: 'Expedientes'),
        ];
      case ModuloApp.recepcion:
        return const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.how_to_reg_outlined), selectedIcon: Icon(Icons.how_to_reg), label: 'Llegadas'),
        ];
      case ModuloApp.admin:
        return const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Resumen'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), selectedIcon: Icon(Icons.medical_services), label: 'Médicos'),
          NavigationDestination(icon: Icon(Icons.local_hospital_outlined), selectedIcon: Icon(Icons.local_hospital), label: 'Hospitales'),
        ];
      case ModuloApp.farmacia:
        return const [
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Recetas'),
        ];
      case ModuloApp.laboratorio:
        return const [
          NavigationDestination(icon: Icon(Icons.biotech_outlined), selectedIcon: Icon(Icons.biotech), label: 'Órdenes'),
        ];
      case ModuloApp.ambulancias:
        return const [
          NavigationDestination(icon: Icon(Icons.airport_shuttle_outlined), selectedIcon: Icon(Icons.airport_shuttle), label: 'Traslados'),
        ];
      case ModuloApp.cirugia:
        return const [
          NavigationDestination(icon: Icon(Icons.health_and_safety_outlined), selectedIcon: Icon(Icons.health_and_safety), label: 'Cirugías'),
        ];
      case ModuloApp.callcenter:
        return const [
          NavigationDestination(icon: Icon(Icons.support_agent_outlined), selectedIcon: Icon(Icons.support_agent), label: 'Llamada'),
          NavigationDestination(icon: Icon(Icons.event_available_outlined), selectedIcon: Icon(Icons.event_available), label: 'Reserva'),
        ];
    }
  }
}

class _Avisos extends StatelessWidget {
  const _Avisos({required this.avisos, required this.onCerrar});

  final List<AvisoCita> avisos;
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context) {
    final primero = avisos.first;
    final extra = avisos.length > 1 ? ' y ${avisos.length - 1} más' : '';
    return Material(
      color: const Color(0xFF9F1239),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            const Icon(Icons.notifications_active_outlined, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${primero.titulo}$extra', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  Text(primero.cuerpo, style: const TextStyle(color: Colors.white, height: 1.3)),
                ],
              ),
            ),
            IconButton(onPressed: onCerrar, icon: const Icon(Icons.close, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class ModulosScreen extends StatelessWidget {
  const ModulosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final nombre = store.sesion?.nombre ?? '';

    return Scaffold(
      backgroundColor: fondo,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 12, 12, 16),
            decoration: const BoxDecoration(gradient: gradienteEncabezado),
            child: Row(
              children: [
                const AvatarIniciales(iniciales: 'S', gradiente: gradientePaciente, tamano: 40),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(nombreAplicacion, maxLines: 2, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: 'Salir',
                  onPressed: store.salir,
                  icon: const Icon(Icons.logout, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              children: [
                const Text('Elige un módulo', style: TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                const SizedBox(height: 6),
                Text(
                  store.demostracion
                      ? 'Recorrido con datos de prueba. No se conecta a la base'
                      : nombre.isEmpty
                          ? 'Cada perfil ve su propio flujo.'
                          : '$nombre, elige cómo vas a entrar.',
                  style: const TextStyle(color: gris, fontSize: 16, height: 1.25),
                ),
                const SizedBox(height: 20),
                if (store.modulosPermitidos.isEmpty)
                  const Text(
                    'Tu usuario de SISCO no tiene un rol de esta aplicación. Pide que te asignen el que te corresponde: derechohabiente, profesional de la salud, farmacia, laboratorio, recepción, ambulancias, cirugías o administración.',
                    style: TextStyle(color: gris, height: 1.4),
                  )
                else
                  for (final modulo in store.modulosPermitidos)
                    _ModuloTarjeta(
                      gradiente: _ficha(modulo).gradiente,
                      icono: _ficha(modulo).icono,
                      titulo: _ficha(modulo).titulo,
                      detalle: _ficha(modulo).detalle,
                      onTap: () => store.elegirModulo(modulo),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FichaModulo {
  const _FichaModulo({required this.gradiente, required this.icono, required this.titulo, required this.detalle});

  final Gradient gradiente;
  final IconData icono;
  final String titulo;
  final String detalle;
}

_FichaModulo _ficha(ModuloApp modulo) {
  switch (modulo) {
    case ModuloApp.paciente:
      return const _FichaModulo(gradiente: gradientePaciente, icono: Icons.person_outline, titulo: 'Derechohabientes', detalle: 'Citas, Meet, tus medicamentos y estudios, y un aviso al consultorio.');
    case ModuloApp.doctor:
      return const _FichaModulo(gradiente: gradienteDoctor, icono: Icons.medical_services_outlined, titulo: 'Doctores', detalle: 'Tu agenda y el expediente de tus pacientes.');
    case ModuloApp.farmacia:
      return const _FichaModulo(gradiente: gradienteFarmacia, icono: Icons.medication_outlined, titulo: 'Farmacia', detalle: 'Aprueba el surtido de cada medicamento y adjunta la evidencia.');
    case ModuloApp.laboratorio:
      return const _FichaModulo(gradiente: gradienteLaboratorio, icono: Icons.biotech_outlined, titulo: 'Laboratorio - Gabinete', detalle: 'Aprueba estudios, escribe el resultado y sube la evidencia.');
    case ModuloApp.recepcion:
      return const _FichaModulo(gradiente: gradienteRecepcion, icono: Icons.how_to_reg_outlined, titulo: 'Recepción', detalle: 'Agenda del día, llegadas y pase con el doctor.');
    case ModuloApp.admin:
      return const _FichaModulo(gradiente: gradienteAdmin, icono: Icons.admin_panel_settings_outlined, titulo: 'Administración', detalle: 'Médicos, red hospitalaria y el panorama del consultorio.');
    case ModuloApp.ambulancias:
      return const _FichaModulo(gradiente: gradienteAmbulancia, icono: Icons.airport_shuttle_outlined, titulo: 'Ambulancias', detalle: 'Asigna la unidad, marca la salida y la llegada al hospital.');
    case ModuloApp.cirugia:
      return const _FichaModulo(gradiente: gradienteCirugia, icono: Icons.health_and_safety_outlined, titulo: 'Cirugías', detalle: 'El cirujano registra la nota cuando el procedimiento ya se realizó.');
    case ModuloApp.callcenter:
      return const _FichaModulo(gradiente: gradienteCallcenter, icono: Icons.support_agent_outlined, titulo: 'Call center', detalle: 'Agenda la llamada, revisa síntomas de alarma y aparta el hueco.');
  }
}

class _ModuloTarjeta extends StatelessWidget {
  const _ModuloTarjeta({
    required this.gradiente,
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.onTap,
  });

  final Gradient gradiente;
  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            decoration: tarjeta(),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(gradient: gradiente, shape: BoxShape.circle),
                  child: Icon(icono, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: const TextStyle(color: texto, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(detalle, style: const TextStyle(color: gris, fontSize: 12, height: 1.35)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../enlaces.dart';
import '../formato.dart';
import '../models/hoja_ingreso.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';
import 'hoja_ingreso_screen.dart';
import 'recorrido_ambulancia_screen.dart';

class AmbulanciasScreen extends StatefulWidget {
  const AmbulanciasScreen({super.key});

  @override
  State<AmbulanciasScreen> createState() => _AmbulanciasScreenState();
}

class _AmbulanciasScreenState extends State<AmbulanciasScreen> {
  final _ambulancia = <String, String>{};
  final _destino = <String, String>{};
  final _notas = <String, TextEditingController>{};
  var _ocupado = '';

  @override
  void dispose() {
    for (final nota in _notas.values) {
      nota.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final abiertos = store.traslados.where((traslado) => traslado.abierto).toList();
    return RefreshIndicator(
      color: azul,
      onRefresh: store.cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Traslados', style: TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            store.demostracion ? 'Recorrido de prueba. El avance no sale de este teléfono.' : 'El avance se guarda en el traslado. No abre un caso de hospitalización.',
            style: const TextStyle(color: suave, height: 1.35),
          ),
          if (store.error != null) ...[
            const SizedBox(height: 8),
            Text(store.error!, style: const TextStyle(color: aviso, height: 1.35)),
          ],
          const SizedBox(height: 14),
          if (store.cargando && abiertos.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator()))
          else if (abiertos.isEmpty)
            const AvisoVacio(texto: 'No hay traslados abiertos.')
          else
            for (final traslado in abiertos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Tarjeta(
                  traslado: traslado,
                  store: store,
                  ambulanciaId: _ambulancia[traslado.id] ?? traslado.hospitalAmbulanciaId,
                  destinoId: _destino[traslado.id] ?? traslado.hospitalDestinoId,
                  nota: _nota(traslado.id),
                  ocupado: _ocupado == traslado.id,
                  onAmbulancia: (valor) => setState(() => _ambulancia[traslado.id] = valor),
                  onDestino: (valor) => setState(() => _destino[traslado.id] = valor),
                  onMover: (estatus) => _mover(store, traslado, estatus),
                ),
              ),
        ],
      ),
    );
  }

  TextEditingController _nota(String id) => _notas.putIfAbsent(id, TextEditingController.new);

  Future<void> _mover(ConsultorioStore store, TrasladoCampo traslado, String estatus) async {
    final ambulancia = _ambulancia[traslado.id] ?? traslado.hospitalAmbulanciaId;
    final destino = _destino[traslado.id] ?? traslado.hospitalDestinoId;
    if (estatus == 'asignado' && ambulancia.isEmpty) {
      _aviso('Elige el hospital que manda la ambulancia.');
      return;
    }
    if (estatus == 'entregado' && destino.isEmpty) {
      _aviso('Indica a qué hospital se llevó al paciente.');
      return;
    }
    setState(() => _ocupado = traslado.id);
    final nota = _nota(traslado.id).text.trim();
    final ok = await store.moverTraslado(
      traslado.id,
      estatus: estatus,
      hospitalAmbulanciaId: ambulancia,
      hospitalDestinoId: destino,
      nota: nota.isEmpty ? _texto(estatus, store, ambulancia, destino) : nota,
    );
    if (!mounted) return;
    setState(() => _ocupado = '');
    _aviso(ok ? 'Traslado actualizado.' : (store.error ?? 'No se pudo guardar el traslado.'));
    if (ok) _nota(traslado.id).clear();
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  String _texto(String estatus, ConsultorioStore store, String ambulancia, String destino) {
    switch (estatus) {
      case 'asignado':
        return 'Ambulancia asignada a ${store.hospitalPorId(ambulancia)?.nombre ?? 'la unidad'}.';
      case 'en_camino':
        return 'Salió la ambulancia.';
      case 'entregado':
        return 'El paciente llegó a ${store.hospitalPorId(destino)?.nombre ?? 'el destino'}.';
      case 'cerrado':
        return 'Traslado cerrado.';
      default:
        return etiquetaTraslado(estatus);
    }
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.traslado,
    required this.store,
    required this.ambulanciaId,
    required this.destinoId,
    required this.nota,
    required this.ocupado,
    required this.onAmbulancia,
    required this.onDestino,
    required this.onMover,
  });

  final TrasladoCampo traslado;
  final ConsultorioStore store;
  final String ambulanciaId;
  final String destinoId;
  final TextEditingController nota;
  final bool ocupado;
  final ValueChanged<String> onAmbulancia;
  final ValueChanged<String> onDestino;
  final ValueChanged<String> onMover;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.nombrePaciente(traslado.pacienteId), style: const TextStyle(color: texto, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          _Estatus(actual: traslado.estatus),
          const SizedBox(height: 10),
          Text('${traslado.folio.isEmpty ? 'Sin folio' : traslado.folio} · ${etiquetaTraslado(traslado.estatus)}', style: const TextStyle(color: suave)),
          if (traslado.motivo.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(traslado.motivo, style: const TextStyle(color: texto)),
          ],
          const SizedBox(height: 8),
          _Dato(etiqueta: 'Dónde está el paciente', valor: [traslado.direccion, traslado.referencia].where((parte) => parte.trim().isNotEmpty).join(' · ')),
          _Dato(etiqueta: 'Hospital asignado', valor: store.hospitalPorId(ambulanciaId)?.nombre ?? 'Sin asignar'),
          _Dato(etiqueta: 'Hospital destino', valor: store.hospitalPorId(destinoId)?.nombre ?? 'Por definir'),
          if (traslado.telefonoContacto.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => abrirSiPuede(context, enlaceTelefono(traslado.telefonoContacto)),
                icon: const Icon(Icons.call_outlined),
                label: Text(traslado.telefonoContacto),
              ),
            ),
          if ((traslado.latitud != null && traslado.longitud != null) || traslado.direccion.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: BotonPastilla(
                texto: 'Ver recorrido',
                icono: Icons.route_outlined,
                expandir: true,
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => RecorridoAmbulanciaScreen(
                      traslado: traslado,
                      paciente: store.nombrePaciente(traslado.pacienteId),
                      ambulancia: store.hospitalPorId(ambulanciaId),
                      destino: store.hospitalPorId(destinoId),
                    ),
                  ));
                },
              ),
            ),
          if (traslado.estatus == 'solicitado' || traslado.estatus == 'asignado')
            _BuscarHospital(etiqueta: 'Hospital que manda la ambulancia', valor: ambulanciaId, hospitales: store.hospitales, onChanged: ocupado ? null : onAmbulancia),
          if (traslado.estatus == 'en_camino' || traslado.estatus == 'asignado')
            _BuscarHospital(etiqueta: 'Hospital destino', valor: destinoId, hospitales: store.hospitales, onChanged: ocupado ? null : onDestino),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BotonPastilla(
              texto: 'Hoja de ingreso',
              icono: Icons.description_outlined,
              expandir: true,
              onPressed: () {
                final paciente = store.porId(traslado.pacienteId);
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => HojaIngresoScreen(
                    traslado: traslado,
                    paciente: store.nombrePaciente(traslado.pacienteId),
                    sexo: paciente?.sexo ?? '',
                    nacimiento: paciente?.fechaNacimiento ?? '',
                    alergiasPaciente: (paciente?.alergias ?? const <String>[]).join(', '),
                    ambulancia: store.hospitalPorId(ambulanciaId)?.nombre ?? '',
                    destino: store.hospitalPorId(destinoId)?.nombre ?? '',
                  ),
                ));
              },
            ),
          ),
          if (traslado.hoja.tieneDatos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(traslado.hoja.signos.isEmpty ? 'Hoja de ingreso del paramédico registrada.' : traslado.hoja.signos, style: const TextStyle(color: gris, fontSize: 13)),
            ),
          if (traslado.bitacora.where((linea) => !esLineaHoja(linea.texto)).isNotEmpty) ...[
            const SizedBox(height: 4),
            const Text('SEGUIMIENTO', style: TextStyle(color: suave, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
            for (final linea in traslado.bitacora.reversed.where((linea) => !esLineaHoja(linea.texto)).take(4))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(linea.texto, style: const TextStyle(color: gris, fontSize: 13)),
              ),
          ],
          if (traslado.estatus == 'entregado') ...[
            const SizedBox(height: 8),
            TextField(controller: nota, decoration: const InputDecoration(labelText: 'Nota de cierre')),
          ],
          const SizedBox(height: 8),
          BotonPastilla(
            texto: _accion(traslado.estatus),
            onPressed: ocupado ? null : () => onMover(_siguiente(traslado.estatus)),
          ),
        ],
      ),
    );
  }

  String _siguiente(String estatus) {
    switch (estatus) {
      case 'solicitado':
        return 'asignado';
      case 'asignado':
        return 'en_camino';
      case 'en_camino':
        return 'entregado';
      default:
        return 'cerrado';
    }
  }

  String _accion(String estatus) {
    switch (estatus) {
      case 'solicitado':
        return 'Asignar ambulancia';
      case 'asignado':
        return 'Salió la ambulancia';
      case 'en_camino':
        return 'Llegó al destino';
      default:
        return 'Cerrar traslado';
    }
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta.toUpperCase(), style: const TextStyle(color: suave, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          Text(valor.isEmpty ? 'Sin dato' : valor, style: const TextStyle(color: texto, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Estatus extends StatelessWidget {
  const _Estatus({required this.actual});

  final String actual;

  static const _pasos = ['solicitado', 'asignado', 'en_camino', 'entregado', 'cerrado'];

  @override
  Widget build(BuildContext context) {
    final indice = _pasos.indexOf(actual);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < _pasos.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: i == indice ? azul : const Color(0xFFF4F7FB),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              etiquetaTraslado(_pasos[i]),
              style: TextStyle(color: i == indice ? Colors.white : suave, fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }
}

class _BuscarHospital extends StatefulWidget {
  const _BuscarHospital({required this.etiqueta, required this.valor, required this.hospitales, required this.onChanged});

  final String etiqueta;
  final String valor;
  final List<HospitalRed> hospitales;
  final ValueChanged<String>? onChanged;

  @override
  State<_BuscarHospital> createState() => _BuscarHospitalState();
}

class _BuscarHospitalState extends State<_BuscarHospital> {
  final _consulta = TextEditingController();

  @override
  void dispose() {
    _consulta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elegido = widget.hospitales.where((hospital) => hospital.id == widget.valor).firstOrNull;
    final consulta = _consulta.text.trim().toLowerCase();
    final coincidencias = consulta.isEmpty
        ? const <HospitalRed>[]
        : widget.hospitales
            .where((hospital) => '${hospital.nombre} ${hospital.ciudad}'.toLowerCase().contains(consulta))
            .take(8)
            .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.etiqueta, style: const TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w700)),
          Text(elegido?.nombre ?? 'Sin elegir', style: const TextStyle(color: texto, fontWeight: FontWeight.w800)),
          TextField(
            controller: _consulta,
            enabled: widget.onChanged != null,
            decoration: const InputDecoration(hintText: 'Escribe el hospital'),
            onChanged: (_) => setState(() {}),
          ),
          for (final hospital in coincidencias)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(hospital.nombre),
              subtitle: hospital.ciudad.isEmpty ? null : Text(hospital.ciudad),
              onTap: widget.onChanged == null
                  ? null
                  : () {
                      widget.onChanged!(hospital.id);
                      _consulta.clear();
                      setState(() {});
                    },
            ),
        ],
      ),
    );
  }
}

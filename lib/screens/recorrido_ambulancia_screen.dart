import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../enlaces.dart';
import '../formato.dart';
import '../models/consultorio.dart';
import '../services/recorrido_ambulancia.dart';
import '../theme/sisco_theme.dart';

class RecorridoAmbulanciaScreen extends StatefulWidget {
  const RecorridoAmbulanciaScreen({
    super.key,
    required this.traslado,
    required this.paciente,
    this.ambulancia,
    this.destino,
  });

  final TrasladoCampo traslado;
  final String paciente;
  final HospitalRed? ambulancia;
  final HospitalRed? destino;

  @override
  State<RecorridoAmbulanciaScreen> createState() => _RecorridoAmbulanciaScreenState();
}

class _RecorridoAmbulanciaScreenState extends State<RecorridoAmbulanciaScreen> {
  PuntoMapa? _paciente;
  PuntoMapa? _unidad;
  PuntoMapa? _hospital;
  RutaCalle? _ruta;
  var _listo = false;
  var _aproximada = false;
  var _aviso = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _preparar());
  }

  Future<void> _preparar() async {
    final paciente = await _puntoPaciente();
    final unidad = await _puntoHospital(widget.ambulancia, 'Ambulancia');
    final hospital = await _puntoHospital(widget.destino, 'Hospital destino');
    if (!mounted) return;
    setState(() {
      _paciente = paciente;
      _unidad = unidad;
      _hospital = hospital;
      _listo = true;
      _aviso = paciente == null
          ? 'Este traslado no tiene la ubicación del paciente.'
          : unidad == null && vaPorElPaciente(widget.traslado.estatus)
              ? 'Asigna el hospital de la ambulancia para ver de dónde sale.'
              : '';
    });
    final tramo = armarTramo(
      estatus: widget.traslado.estatus,
      paciente: paciente,
      unidad: unidad,
      hospitalDestino: hospital,
    );
    if (tramo == null) return;
    try {
      final ruta = await pedirRuta(tramo.salida.latitud, tramo.salida.longitud, tramo.llegada.latitud, tramo.llegada.longitud);
      if (!mounted) return;
      setState(() {
        _ruta = ruta;
        _aproximada = ruta == null;
      });
    } catch (_) {
      if (mounted) setState(() => _aproximada = true);
    }
  }

  Future<PuntoMapa?> _puntoPaciente() async {
    final traslado = widget.traslado;
    final detalle = [traslado.direccion, traslado.referencia].where((parte) => parte.trim().isNotEmpty).join(' · ');
    if (traslado.latitud != null && traslado.longitud != null) {
      return PuntoMapa(latitud: traslado.latitud!, longitud: traslado.longitud!, titulo: 'Paciente', detalle: detalle);
    }
    try {
      final punto = await ubicarDireccion([traslado.direccion, 'México'].where((parte) => parte.trim().isNotEmpty).join(', '));
      if (punto == null) return null;
      return PuntoMapa(latitud: punto.lat, longitud: punto.lng, titulo: 'Paciente', detalle: detalle);
    } catch (_) {
      return null;
    }
  }

  Future<PuntoMapa?> _puntoHospital(HospitalRed? hospital, String titulo) async {
    if (hospital == null) return null;
    if (hospital.latitud != null && hospital.longitud != null) {
      return PuntoMapa(latitud: hospital.latitud!, longitud: hospital.longitud!, titulo: titulo, detalle: hospital.nombre);
    }
    try {
      final punto = await ubicarDireccion([hospital.direccion, hospital.ciudad, hospital.nombre, 'México'].where((parte) => parte.trim().isNotEmpty).join(', '));
      if (punto == null) return null;
      return PuntoMapa(latitud: punto.lat, longitud: punto.lng, titulo: titulo, detalle: hospital.nombre);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tramo = armarTramo(
      estatus: widget.traslado.estatus,
      paciente: _paciente,
      unidad: _unidad,
      hospitalDestino: _hospital,
    );
    return Scaffold(
      backgroundColor: fondo,
      body: !_listo
          ? const Center(child: CircularProgressIndicator(color: azul))
          : Stack(
              children: [
                Positioned.fill(child: _Mapa(paciente: _paciente, tramo: tramo, ruta: _ruta)),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 18,
                  right: 16,
                  child: const Text('© OpenStreetMap', style: TextStyle(color: suave, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 12,
                  child: Material(
                    color: Colors.white,
                    elevation: 3,
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: marino),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: MediaQuery.paddingOf(context).bottom + 12,
                  child: _Ficha(
                    paciente: widget.paciente,
                    traslado: widget.traslado,
                    tramo: tramo,
                    ruta: _ruta,
                    aproximada: _aproximada,
                    aviso: _aviso,
                  ),
                ),
              ],
            ),
    );
  }
}

class _Mapa extends StatelessWidget {
  const _Mapa({required this.paciente, required this.tramo, required this.ruta});

  final PuntoMapa? paciente;
  final TramoMapa? tramo;
  final RutaCalle? ruta;

  @override
  Widget build(BuildContext context) {
    final ancla = tramo?.llegada ?? paciente;
    if (ancla == null) {
      return const ColoredBox(
        color: fondo,
        child: Center(child: Icon(Icons.map_outlined, color: suave, size: 48)),
      );
    }
    final puntos = ruta == null
        ? [
            if (tramo != null) LatLng(tramo!.salida.latitud, tramo!.salida.longitud),
            LatLng(ancla.latitud, ancla.longitud),
          ]
        : [for (final punto in ruta!.puntos) LatLng(punto.lat, punto.lng)];
    final encuadre = puntos.length < 2 ? <LatLng>[LatLng(ancla.latitud, ancla.longitud)] : puntos;
    return FlutterMap(
      key: ValueKey(ruta?.metros ?? puntos.length),
      options: MapOptions(
        initialCenter: LatLng(ancla.latitud, ancla.longitud),
        initialZoom: 14,
        initialCameraFit: encuadre.length < 2
            ? null
            : CameraFit.coordinates(
                coordinates: encuadre,
                padding: const EdgeInsets.fromLTRB(48, 96, 48, 280),
                maxZoom: 16,
              ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sisco.hospitales.sisco_hospitales_mobile',
        ),
        if (puntos.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(points: puntos, strokeWidth: 7, color: Colors.white),
              Polyline(points: puntos, strokeWidth: 4, color: encabezado),
            ],
          ),
        MarkerLayer(
          markers: [
            if (tramo != null)
              Marker(
                point: LatLng(tramo!.salida.latitud, tramo!.salida.longitud),
                width: 44,
                height: 44,
                child: _Pin(
                  icono: tramo!.vaPorElPaciente ? Icons.airport_shuttle : Icons.person,
                  color: tramo!.vaPorElPaciente ? marino : cian,
                ),
              ),
            Marker(
              point: LatLng(ancla.latitud, ancla.longitud),
              width: 44,
              height: 44,
              child: _Pin(
                icono: tramo?.vaPorElPaciente == false ? Icons.local_hospital : Icons.person,
                color: tramo?.vaPorElPaciente == false ? marino : cian,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.icono, required this.color});

  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x330F172A), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Icon(icono, color: Colors.white, size: 20),
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.paciente,
    required this.traslado,
    required this.tramo,
    required this.ruta,
    required this.aproximada,
    required this.aviso,
  });

  final String paciente;
  final TrasladoCampo traslado;
  final TramoMapa? tramo;
  final RutaCalle? ruta;
  final bool aproximada;
  final String aviso;

  @override
  Widget build(BuildContext context) {
    final llegada = tramo?.vaPorElPaciente == false ? tramo!.llegada.detalle : paciente;
    final salida = tramo == null
        ? 'Ambulancia sin hospital'
        : tramo!.vaPorElPaciente
            ? tramo!.salida.detalle
            : paciente;
    return Material(
      color: Colors.white,
      elevation: 12,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    etiquetaTraslado(traslado.estatus).toUpperCase(),
                    style: const TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                  ),
                ),
                if (ruta != null)
                  Text(textoTiempo(ruta!.segundos), style: const TextStyle(color: marino, fontSize: 28, fontWeight: FontWeight.w800)),
              ],
            ),
            if (ruta != null)
              Text(
                '${textoDistancia(ruta!.metros)} · en auto',
                style: const TextStyle(color: suave, fontWeight: FontWeight.w600),
              )
            else if (aproximada)
              const Text('Recorrido en línea directa', style: TextStyle(color: suave, fontWeight: FontWeight.w600)),
            if (aviso.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(aviso, style: const TextStyle(color: marino, height: 1.3)),
            ],
            const SizedBox(height: 12),
            _Parada(color: marino, titulo: salida, detalle: tramo?.vaPorElPaciente == false ? 'Sale con el paciente' : 'Sale la ambulancia', ultima: false),
            _Parada(
              color: cian,
              titulo: llegada,
              detalle: tramo?.vaPorElPaciente == false ? 'Hospital destino' : (traslado.direccion.isEmpty ? 'Punto del paciente' : traslado.direccion),
              ultima: true,
            ),
            if (tramo != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => abrirSiPuede(
                    context,
                    rutaHasta(
                      destino: '${tramo!.llegada.latitud},${tramo!.llegada.longitud}',
                      origen: '${tramo!.salida.latitud},${tramo!.salida.longitud}',
                    ),
                  ),
                  icon: const Icon(Icons.navigation_outlined),
                  label: const Text('Navegar'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Parada extends StatelessWidget {
  const _Parada({required this.color, required this.titulo, required this.detalle, required this.ultima});

  final Color color;
  final String titulo;
  final String detalle;
  final bool ultima;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          child: Column(
            children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              if (!ultima) Container(width: 2, height: 28, color: const Color(0xFFD7DEE8)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: ultima ? 0 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: marino, fontWeight: FontWeight.w800)),
                Text(detalle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: suave, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/agenda_libre.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class ReservaScreen extends StatefulWidget {
  const ReservaScreen({super.key});

  @override
  State<ReservaScreen> createState() => _ReservaScreenState();
}

class _HuecoVisible {
  const _HuecoVisible({required this.hospital, required this.medico, required this.hueco});

  final HospitalRed hospital;
  final Medico medico;
  final HuecoLibre hueco;
}

class _ReservaScreenState extends State<ReservaScreen> {
  final _sede = TextEditingController();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  String _hospitalId = '';
  _HuecoVisible? _elegido;
  var _guardando = false;

  @override
  void dispose() {
    _sede.dispose();
    _nombre.dispose();
    _telefono.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final sedes = _sedes(store);
    final huecos = _huecos(store, sedes);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text('Reserva de hueco', style: TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Horarios libres de los próximos 7 días. La cita entra sin confirmar.', style: TextStyle(color: gris, height: 1.3)),
        const SizedBox(height: 14),
        TextField(
          controller: _sede,
          onChanged: (_) => setState(() {
            _hospitalId = '';
            _elegido = null;
          }),
          decoration: const InputDecoration(hintText: 'Buscar consultorio o ciudad', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 10),
        if (store.consultoriosAgenda.isEmpty)
          const AvisoVacio(texto: 'No hay consultorios activos en el contrato.')
        else if (_sede.text.trim().isEmpty && store.consultoriosAgenda.length > 12)
          AvisoVacio(texto: 'Hay ${store.consultoriosAgenda.length} sedes. Escribe el nombre o la ciudad.')
        else if (sedes.isEmpty)
          const AvisoVacio(texto: 'Ningún consultorio coincide.')
        else
          for (final sede in sedes.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() {
                    _hospitalId = sede.id;
                    _elegido = null;
                  }),
                  child: Ink(
                    decoration: tarjeta().copyWith(
                      border: Border.all(color: _hospitalId == sede.id ? encabezado : linea),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Text(sede.nombre, style: const TextStyle(fontWeight: FontWeight.w700, color: texto)),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 8),
        if (_hospitalId.isNotEmpty && huecos.isEmpty)
          const AvisoVacio(texto: 'Los médicos de esta sede no tienen horario libre en los próximos 7 días.')
        else
          for (final visible in huecos.take(20))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () => setState(() => _elegido = visible),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  backgroundColor: _elegido?.hueco.inicio == visible.hueco.inicio && _elegido?.medico.id == visible.medico.id ? tinte : null,
                ),
                child: Text('${fechaCorta(visible.hueco.inicio)} ${horaDe(visible.hueco.inicio)} · ${visible.medico.nombreCompleto}'),
              ),
            ),
        const SizedBox(height: 12),
        TextField(controller: _nombre, decoration: const InputDecoration(labelText: 'Nombre')),
        const SizedBox(height: 10),
        TextField(controller: _telefono, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono')),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _elegido == null || _guardando ? null : () => _reservar(store),
          child: Text(_guardando ? 'Guardando…' : 'Pedir cita'),
        ),
      ],
    );
  }

  List<HospitalRed> _sedes(ConsultorioStore store) {
    final consulta = limpio(_sede.text.trim());
    final base = store.consultoriosAgenda;
    if (consulta.isEmpty) return base.length > 12 ? const [] : base;
    return base.where((sede) => limpio('${sede.nombre} ${sede.ciudad}').contains(consulta)).toList();
  }

  List<_HuecoVisible> _huecos(ConsultorioStore store, List<HospitalRed> sedes) {
    HospitalRed? hospital;
    for (final sede in store.consultoriosAgenda) {
      if (sede.id == _hospitalId) hospital = sede;
    }
    hospital ??= sedes.length == 1 ? sedes.first : null;
    final sede = hospital;
    if (sede == null) return const [];
    final salida = <_HuecoVisible>[];
    for (final medico in store.medicos.where((item) => store.medicoVigente(item) && item.hospitales.contains(sede.id))) {
      for (final hueco in store.huecosDe(medico.id, sede.id, dias: 7)) {
        salida.add(_HuecoVisible(hospital: sede, medico: medico, hueco: hueco));
      }
    }
    salida.sort((a, b) => a.hueco.inicio.compareTo(b.hueco.inicio));
    return salida;
  }

  Future<void> _reservar(ConsultorioStore store) async {
    final elegido = _elegido;
    if (elegido == null) return;
    setState(() => _guardando = true);
    final resultado = await store.reservarHueco(
      nombre: _nombre.text,
      telefono: _telefono.text,
      hospitalId: elegido.hospital.id,
      medicoId: elegido.medico.id,
      inicio: elegido.hueco.inicio,
      fin: elegido.hueco.fin,
    );
    if (!mounted) return;
    setState(() {
      _guardando = false;
      if (resultado.ok) {
        _nombre.clear();
        _telefono.clear();
        _elegido = null;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resultado.aviso)));
  }
}

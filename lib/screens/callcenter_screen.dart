import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/agenda_libre.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';
import '../widgets/poliza_lectura.dart';

const _servicios = ['Médico general', 'Médico especialista', 'Gabinete', 'Cirugía'];

const _sintomas = <(String, String)>[
  ('pecho', 'Dolor u opresión fuerte en el pecho'),
  ('respirar', 'Mucha dificultad para respirar'),
  ('derrame', 'Cara caída, debilidad de un lado del cuerpo o dificultad repentina para hablar'),
  ('conciencia', 'Desmayo, convulsión o confusión repentina'),
  ('sangrado', 'Sangrado abundante que no se detiene, o vómito con sangre'),
  ('golpe', 'Caída o golpe fuerte en la cabeza, o posible fractura'),
  ('autolesion', 'Dice que quiere hacerse daño o quitarse la vida'),
];

class CallCenterScreen extends StatefulWidget {
  const CallCenterScreen({super.key});

  @override
  State<CallCenterScreen> createState() => _CallCenterScreenState();
}

class _CallCenterScreenState extends State<CallCenterScreen> {
  final _busqueda = TextEditingController();
  final _hospital = TextEditingController();
  final _medico = TextEditingController();
  final _motivo = TextEditingController();
  Paciente? _paciente;
  String _llamadaId = '';
  final _marcados = <String, bool>{};
  var _sinAlarma = false;
  var _servicio = 'Médico general';
  var _especialidad = '';
  var _teleconsulta = true;
  var _hospitalId = '';
  var _medicoId = '';
  HuecoLibre? _hueco;
  var _guardando = false;

  @override
  void dispose() {
    _busqueda.dispose();
    _hospital.dispose();
    _medico.dispose();
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final paciente = _paciente;
    final alarmas = _sintomas.where((item) => _marcados[item.$1] == true).map((item) => item.$2).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text('Llamada', style: TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Busca al derechohabiente, revisa los síntomas de alarma y aparta el horario.', style: TextStyle(color: gris, height: 1.3)),
        const SizedBox(height: 14),
        if (paciente == null) ..._buscar(store) else ..._elegido(store, paciente, alarmas),
        if (store.llamadasSinAgendar.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text('LLAMADAS SIN AGENDAR (${store.llamadasSinAgendar.length})', style: const TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          for (final cita in store.llamadasSinAgendar.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Tarjeta(
                titulo: store.nombrePaciente(cita.pacienteId),
                detalle: cita.motivo.isEmpty ? cita.tipoServicio : '${cita.motivo} · ${cita.tipoServicio}',
                elegido: cita.id == _llamadaId,
                onTap: () => _tomarLlamada(store, cita),
              ),
            ),
        ],
        if (store.agendadasHoyPorCat().isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('AGENDADAS HOY (${store.agendadasHoyPorCat().length})', style: const TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          for (final cita in store.agendadasHoyPorCat())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${store.nombrePaciente(cita.pacienteId)} · ${cita.inicio == null ? '' : '${fechaCorta(cita.inicio!)} ${horaDe(cita.inicio!)}'} · ${cita.videollamada ? 'Teleconsulta' : 'Presencial'}',
                style: const TextStyle(color: texto, height: 1.3),
              ),
            ),
        ],
      ],
    );
  }

  List<Widget> _buscar(ConsultorioStore store) {
    final consulta = _busqueda.text.trim();
    final coincidencias = consulta.length < 2 ? const <Paciente>[] : store.buscarDerechohabientes(consulta);
    return [
      TextField(
        controller: _busqueda,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(hintText: 'Nombre, afiliación o teléfono', prefixIcon: Icon(Icons.search)),
      ),
      const SizedBox(height: 10),
      if (consulta.length < 2)
        const AvisoVacio(texto: 'Escribe al menos dos letras o números.')
      else if (coincidencias.isEmpty)
        const AvisoVacio(texto: 'Ningún derechohabiente activo coincide.')
      else
        for (final item in coincidencias)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Tarjeta(
              titulo: item.nombreCompleto,
              detalle: [if (item.afiliacion.isNotEmpty) 'Afiliación ${item.afiliacion}', if (item.telefono.isNotEmpty) item.telefono].join(' · '),
              onTap: () => _elegir(item),
            ),
          ),
    ];
  }

  List<Widget> _elegido(ConsultorioStore store, Paciente paciente, List<String> alarmas) {
    return [
      _Tarjeta(
        titulo: paciente.nombreCompleto,
        detalle: [if (paciente.afiliacion.isNotEmpty) 'Afiliación ${paciente.afiliacion}', if (paciente.telefono.isNotEmpty) paciente.telefono].join(' · '),
        onTap: _reiniciar,
        accion: 'Cambiar',
      ),
      const SizedBox(height: 12),
      PolizaLectura(paciente: paciente),
      const SizedBox(height: 16),
      const Text('Síntomas de alarma', style: TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      if (_sinAlarma)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Expanded(child: Text('No refiere síntomas de alarma.', style: TextStyle(color: Color(0xFF166534), fontWeight: FontWeight.w700))),
              TextButton(onPressed: () => setState(() => _sinAlarma = false), child: const Text('Revisar')),
            ],
          ),
        )
      else ...[
        for (final sintoma in _sintomas)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _marcados[sintoma.$1] ?? false,
            onChanged: (valor) => setState(() => _marcados[sintoma.$1] = valor ?? false),
            title: Text(sintoma.$2, style: const TextStyle(color: texto, fontSize: 15, height: 1.25)),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        if (alarmas.isEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(onPressed: () => setState(() => _sinAlarma = true), child: const Text('No tiene ninguno')),
          )
        else
          _urgencia(store, paciente, alarmas),
      ],
      if (_sinAlarma) ..._agendar(store, paciente),
    ];
  }

  Widget _urgencia(ConsultorioStore store, Paciente paciente, List<String> alarmas) {
    final autolesion = _marcados['autolesion'] == true;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Posible urgencia. No agendes la cita.', style: TextStyle(color: Color(0xFF9F1239), fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Dile: «Llame ahora al 911 o vaya a urgencias del hospital más cercano. No espere a una cita».', style: TextStyle(color: Color(0xFF9F1239), height: 1.3)),
          if (autolesion) ...[
            const SizedBox(height: 6),
            const Text('No lo dejes solo en la llamada. También puede llamar a la Línea de la Vida: 800 911 2000.', style: TextStyle(color: Color(0xFF9F1239), height: 1.3)),
          ],
          const SizedBox(height: 8),
          if (paciente.contactos.isEmpty)
            const Text('Sin contacto de emergencia registrado.', style: TextStyle(color: texto))
          else
            for (final contacto in paciente.contactos)
              Text('${contacto.nombre}${contacto.parentesco.isEmpty ? '' : ' (${contacto.parentesco})'}: ${contacto.telefono.isEmpty ? 'sin teléfono' : contacto.telefono}', style: const TextStyle(color: texto, height: 1.3)),
          const SizedBox(height: 6),
          Text(alarmas.join('; '), style: const TextStyle(color: gris, height: 1.3)),
          const SizedBox(height: 10),
          if (store.modulosPermitidos.contains(ModuloApp.ambulancias))
            FilledButton(
              onPressed: () async {
                final texto = 'Síntomas referidos: ${alarmas.join('; ')}. No se agendó cita; se indicó llamar al 911 y se solicitó ambulancia.';
                await store.reportarUrgencia(paciente.id, texto, citaId: _llamadaId);
                if (!context.mounted) return;
                await store.elegirModulo(ModuloApp.ambulancias);
              },
              child: const Text('Enviar ambulancia'),
            ),
        ],
      ),
    );
  }

  List<Widget> _agendar(ConsultorioStore store, Paciente paciente) {
    final especialidades = store.medicos.where((medico) => medico.esEspecialista && medico.especialidad.trim().isNotEmpty).map((medico) => medico.especialidad.trim()).toSet().toList()..sort();
    final sedes = _sedes(store);
    final medicos = _medicos(store);
    final dias = <DateTime, List<HuecoLibre>>{};
    if (_medicoId.isNotEmpty && _hospitalId.isNotEmpty) {
      for (final hueco in store.huecosDe(_medicoId, _hospitalId)) {
        final dia = DateTime(hueco.inicio.year, hueco.inicio.month, hueco.inicio.day);
        dias.putIfAbsent(dia, () => []).add(hueco);
      }
    }
    final diaElegido = _hueco == null ? null : DateTime(_hueco!.inicio.year, _hueco!.inicio.month, _hueco!.inicio.day);
    final horas = diaElegido == null ? const <HuecoLibre>[] : (dias[diaElegido] ?? const <HuecoLibre>[]);
    return [
      const SizedBox(height: 18),
      const Text('Servicio', style: TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final servicio in _servicios)
            ChoiceChip(
              label: Text(servicio),
              selected: _servicio == servicio,
              onSelected: (_) => setState(() {
                _servicio = servicio;
                _medicoId = '';
                _hueco = null;
              }),
            ),
        ],
      ),
      if (_servicio == 'Médico especialista') ...[
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _especialidad,
          decoration: const InputDecoration(labelText: 'Especialidad'),
          items: [
            const DropdownMenuItem(value: '', child: Text('Cualquiera')),
            for (final item in especialidades) DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: (valor) => setState(() {
            _especialidad = valor ?? '';
            _medicoId = '';
            _hueco = null;
          }),
        ),
      ],
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Teleconsulta por Meet'),
        value: _teleconsulta,
        onChanged: (valor) => setState(() => _teleconsulta = valor),
      ),
      TextField(
        controller: _motivo,
        maxLength: 250,
        decoration: const InputDecoration(labelText: 'Motivo que refiere'),
      ),
      const SizedBox(height: 8),
      const Text('Consultorio', style: TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      TextField(
        controller: _hospital,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(hintText: 'Filtrar por nombre o ciudad', prefixIcon: Icon(Icons.search)),
      ),
      const SizedBox(height: 8),
      if (sedes.isEmpty)
        const AvisoVacio(texto: 'No hay consultorios que coincidan. Escribe el nombre o la ciudad.')
      else
        for (final sede in sedes.take(8))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Tarjeta(
              titulo: sede.nombre,
              detalle: sede.ciudad.isEmpty ? _textoSede(store, sede) : '${sede.ciudad} · ${_textoSede(store, sede)}',
              elegido: sede.id == _hospitalId,
              onTap: () => setState(() {
                _hospitalId = sede.id;
                _medicoId = '';
                _hueco = null;
              }),
            ),
          ),
      if (_hospitalId.isNotEmpty) ...[
        const SizedBox(height: 8),
        const Text('Médico y horario', style: TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        TextField(
          controller: _medico,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Buscar médico', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 8),
        if (medicos.isEmpty)
          const AvisoVacio(texto: 'Ningún médico de este hospital coincide con el servicio.')
        else
          for (final medico in medicos.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Tarjeta(
                titulo: medico.nombreCompleto,
                detalle: _textoMedico(store, medico),
                elegido: medico.id == _medicoId,
                onTap: () {
                  final libres = store.huecosDe(medico.id, _hospitalId);
                  setState(() {
                    _medicoId = medico.id;
                    _hueco = libres.isEmpty ? null : libres.first;
                  });
                },
              ),
            ),
        if (dias.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final dia in dias.keys)
                ChoiceChip(
                  label: Text('${fechaCorta(dia)} · ${dias[dia]!.length}'),
                  selected: diaElegido == dia,
                  onSelected: (_) => setState(() => _hueco = dias[dia]!.first),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hueco in horas)
                ChoiceChip(
                  label: Text(horaDe(hueco.inicio)),
                  selected: _hueco?.inicio == hueco.inicio,
                  onSelected: (_) => setState(() => _hueco = hueco),
                ),
            ],
          ),
        ],
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _hueco == null || _guardando ? null : () => _agendarCita(store, paciente),
        child: Text(_guardando ? 'Agendando…' : 'Agendar ${_teleconsulta ? 'teleconsulta' : 'cita'}'),
      ),
    ];
  }

  List<HospitalRed> _sedes(ConsultorioStore store) {
    final consulta = limpio(_hospital.text.trim());
    final base = store.consultoriosAgenda;
    if (consulta.isEmpty) return base.length > 12 ? const [] : base;
    return base.where((sede) => limpio('${sede.nombre} ${sede.ciudad}').contains(consulta)).toList();
  }

  List<Medico> _medicos(ConsultorioStore store) {
    final consulta = limpio(_medico.text.trim());
    return store.medicos.where((medico) {
      if (!store.medicoVigente(medico) || !medico.hospitales.contains(_hospitalId)) return false;
      if (_servicio == 'Médico especialista' && (!medico.esEspecialista || (_especialidad.isNotEmpty && medico.especialidad != _especialidad))) return false;
      if (consulta.isEmpty) return true;
      return limpio('${medico.nombreCompleto} ${medico.especialidad} ${medico.cedula}').contains(consulta);
    }).toList();
  }

  String _textoSede(ConsultorioStore store, HospitalRed sede) {
    final conHorario = _medicosDe(store, sede.id).where((medico) => store.huecosDe(medico.id, sede.id).isNotEmpty).length;
    if (conHorario > 0) return '$conHorario con horario libre';
    return 'Sin horario libre en 14 días';
  }

  Iterable<Medico> _medicosDe(ConsultorioStore store, String hospitalId) {
    return store.medicos.where((medico) {
      if (!store.medicoVigente(medico) || !medico.hospitales.contains(hospitalId)) return false;
      if (_servicio == 'Médico especialista' && (!medico.esEspecialista || (_especialidad.isNotEmpty && medico.especialidad != _especialidad))) return false;
      return true;
    });
  }

  String _textoMedico(ConsultorioStore store, Medico medico) {
    final libres = store.huecosDe(medico.id, _hospitalId);
    final especialidad = medico.esEspecialista && medico.especialidad.isNotEmpty ? medico.especialidad : 'Médico general';
    if (libres.isEmpty) return '$especialidad · sin horario en 14 días';
    return '$especialidad · ${libres.length} libres · próximo ${fechaCorta(libres.first.inicio)} ${horaDe(libres.first.inicio)}';
  }

  void _elegir(Paciente paciente) {
    setState(() {
      _paciente = paciente;
      _llamadaId = '';
      _marcados.clear();
      _sinAlarma = false;
      _hospitalId = '';
      _medicoId = '';
      _hueco = null;
    });
  }

  void _tomarLlamada(ConsultorioStore store, Cita cita) {
    final paciente = store.porId(cita.pacienteId);
    if (paciente == null) return;
    setState(() {
      _paciente = paciente;
      _llamadaId = cita.id;
      _servicio = _servicios.contains(cita.tipoServicio) ? cita.tipoServicio : 'Médico general';
      _motivo.text = cita.motivo == 'Llamada CAT' || cita.motivo == 'Llamada de call center' ? '' : cita.motivo;
      _marcados.clear();
      _sinAlarma = false;
      _hospitalId = '';
      _medicoId = '';
      _hueco = null;
    });
  }

  void _reiniciar() {
    setState(() {
      _paciente = null;
      _llamadaId = '';
      _busqueda.clear();
      _motivo.clear();
      _marcados.clear();
      _sinAlarma = false;
      _hospitalId = '';
      _medicoId = '';
      _hueco = null;
    });
  }

  Future<void> _agendarCita(ConsultorioStore store, Paciente paciente) async {
    final hueco = _hueco;
    if (hueco == null) return;
    setState(() => _guardando = true);
    final resultado = await store.agendarDesdeCat(
      pacienteId: paciente.id,
      hospitalId: _hospitalId,
      medicoId: _medicoId,
      inicio: hueco.inicio,
      fin: hueco.fin,
      servicio: _servicio,
      motivo: _motivo.text,
      teleconsulta: _teleconsulta,
      llamadaId: _llamadaId,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    if (resultado.ok) _reiniciar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resultado.aviso)));
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.detalle, required this.onTap, this.elegido = false, this.accion});

  final String titulo;
  final String detalle;
  final VoidCallback onTap;
  final bool elegido;
  final String? accion;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          width: double.infinity,
          decoration: tarjeta().copyWith(border: Border.all(color: elegido ? encabezado : linea)),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: const TextStyle(color: texto, fontWeight: FontWeight.w800)),
                    if (detalle.isNotEmpty) Text(detalle, style: const TextStyle(color: gris, height: 1.3)),
                  ],
                ),
              ),
              if (accion != null) Text(accion!, style: const TextStyle(color: azul, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class ReferenciasScreen extends StatefulWidget {
  const ReferenciasScreen({super.key});

  @override
  State<ReferenciasScreen> createState() => _ReferenciasScreenState();
}

class _ReferenciasScreenState extends State<ReferenciasScreen> {
  final _busqueda = TextEditingController();

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final consulta = limpio(_busqueda.text);
    final muchas = store.referencias.length > 24;
    final filas = store.referencias.where((item) {
      if (consulta.isEmpty) return !muchas || item.abierta;
      final texto = limpio('${store.nombrePaciente(item.pacienteId)} ${item.folio} ${item.especialidadDestino} ${item.motivo}');
      return texto.contains(consulta);
    }).take(40).toList();
    return Scaffold(
      backgroundColor: fondo,
      appBar: const BarraGradiente(titulo: 'Referencias'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _NuevaReferencia())),
        icon: const Icon(Icons.add),
        label: const Text('Referir'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
        children: [
          const Text(
            'Referencia a otra sede o interconsulta en el mismo hospital. El destino recibe, atiende y deja la respuesta.',
            style: TextStyle(color: suave, height: 1.35),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _busqueda,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Buscar paciente, folio o especialidad', prefixIcon: Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          if (filas.isEmpty)
            AvisoVacio(
              texto: consulta.isEmpty && muchas
                  ? 'Hay ${store.referencias.length} solicitudes. Escribe para verlas. Arriba solo quedan las que siguen abiertas.'
                  : 'No hay solicitudes con ese criterio.',
            )
          else
            for (final item in filas)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Tarjeta(item: item),
              ),
        ],
      ),
    );
  }
}

class _Tarjeta extends StatefulWidget {
  const _Tarjeta({required this.item});

  final ReferenciaCampo item;

  @override
  State<_Tarjeta> createState() => _TarjetaState();
}

class _TarjetaState extends State<_Tarjeta> {
  final _nota = TextEditingController();
  final _hallazgos = TextEditingController();
  final _indicaciones = TextEditingController();
  var _ocupado = false;
  var _abierta = false;

  @override
  void dispose() {
    _nota.dispose();
    _hallazgos.dispose();
    _indicaciones.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final item = widget.item;
    final destino = store.hospitalPorId(item.hospitalDestinoId)?.nombre ?? item.unidadExterna;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.nombrePaciente(item.pacienteId), style: const TextStyle(color: marino, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            '${item.tipo == 'interconsulta' ? 'Interconsulta' : 'Referencia'} · ${item.especialidadDestino} · ${etiquetaReferencia(item.estatus)}',
            style: const TextStyle(color: gris, fontSize: 13),
          ),
          if (destino.isNotEmpty) Text(destino, style: const TextStyle(color: suave, fontSize: 13)),
          Text(item.motivo, style: const TextStyle(color: texto)),
          TextButton(onPressed: () => setState(() => _abierta = !_abierta), child: Text(_abierta ? 'Ocultar' : 'Atender')),
          if (_abierta) ...[
            Text(item.resumenClinico, style: const TextStyle(color: gris, height: 1.3)),
            if (item.estatus == 'solicitada' || item.estatus == 'recibida') ...[
              const SizedBox(height: 8),
              TextField(controller: _nota, decoration: const InputDecoration(labelText: 'Nota o motivo de salida')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (item.estatus == 'solicitada')
                    FilledButton(onPressed: _ocupado ? null : () => _mover(store, estatus: 'recibida', nota: 'Solicitud recibida.'), child: const Text('Recibir')),
                  if (item.estatus == 'recibida')
                    FilledButton(onPressed: _ocupado ? null : () => _mover(store, estatus: 'atendida', nota: 'Paciente atendido.'), child: const Text('Atendida')),
                  TextButton(onPressed: _ocupado ? null : () => _mover(store, estatus: 'rechazada', nota: 'Rechazada. ${_nota.text}', motivo: _nota.text), child: const Text('Rechazar')),
                  TextButton(onPressed: _ocupado ? null : () => _mover(store, estatus: 'cancelada', nota: 'Cancelada. ${_nota.text}', motivo: _nota.text), child: const Text('Cancelar')),
                ],
              ),
            ],
            if (item.estatus == 'recibida' || item.estatus == 'atendida' || item.estatus == 'contrarreferida') ...[
              const SizedBox(height: 8),
              TextField(controller: _hallazgos, decoration: const InputDecoration(labelText: 'Hallazgos')),
              const SizedBox(height: 8),
              TextField(controller: _indicaciones, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Indicaciones para el médico de origen')),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _ocupado ? null : () => _mover(store, estatus: 'contrarreferida', nota: 'Respuesta enviada al médico de origen.', hallazgos: _hallazgos.text, indicaciones: _indicaciones.text),
                child: Text(item.tipo == 'interconsulta' ? 'Enviar respuesta' : 'Enviar contrarreferencia'),
              ),
            ],
            if (item.estatus == 'contrarreferida')
              TextButton(onPressed: _ocupado ? null : () => _mover(store, estatus: 'cerrada', nota: 'Solicitud cerrada.'), child: const Text('Cerrar solicitud')),
            if (item.hallazgos.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.hallazgos, style: const TextStyle(color: texto)),
              if (item.indicaciones.isNotEmpty) Text(item.indicaciones, style: const TextStyle(color: gris)),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _mover(
    ConsultorioStore store, {
    required String estatus,
    required String nota,
    String motivo = '',
    String hallazgos = '',
    String indicaciones = '',
  }) async {
    if ((estatus == 'rechazada' || estatus == 'cancelada') && motivo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escribe el motivo.')));
      return;
    }
    if (estatus == 'contrarreferida' && (hallazgos.trim().isEmpty || indicaciones.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escribe los hallazgos y las indicaciones.')));
      return;
    }
    setState(() => _ocupado = true);
    final ok = await store.moverReferencia(widget.item.id, estatus: estatus, motivoSalida: motivo, hallazgos: hallazgos, indicaciones: indicaciones, nota: nota);
    if (!mounted) return;
    setState(() => _ocupado = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Solicitud actualizada.' : (store.error ?? 'No se pudo guardar.'))));
  }
}

class _NuevaReferencia extends StatefulWidget {
  const _NuevaReferencia();

  @override
  State<_NuevaReferencia> createState() => _NuevaReferenciaState();
}

class _NuevaReferenciaState extends State<_NuevaReferencia> {
  final _paciente = TextEditingController();
  final _especialidad = TextEditingController();
  final _motivo = TextEditingController();
  final _resumen = TextEditingController();
  final _sede = TextEditingController();
  var _tipo = 'referencia';
  var _urgente = false;
  var _guardando = false;
  String _pacienteId = '';

  @override
  void dispose() {
    _paciente.dispose();
    _especialidad.dispose();
    _motivo.dispose();
    _resumen.dispose();
    _sede.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final consulta = _paciente.text.trim();
    final coincidencias = consulta.length < 2 || _pacienteId.isNotEmpty
        ? const <Paciente>[]
        : store.buscarPacientes(consulta).take(8).toList();
    final sedes = _sede.text.trim().length < 2
        ? const <HospitalRed>[]
        : store.hospitales.where((hospital) => limpio('${hospital.nombre} ${hospital.ciudad}').contains(limpio(_sede.text))).take(8).toList();
    return Scaffold(
      backgroundColor: fondo,
      appBar: const BarraGradiente(titulo: 'Nueva solicitud'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'referencia', label: Text('Referencia')),
              ButtonSegment(value: 'interconsulta', label: Text('Interconsulta')),
            ],
            selected: {_tipo},
            onSelectionChanged: (valor) => setState(() => _tipo = valor.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _paciente,
            onChanged: (_) => setState(() => _pacienteId = ''),
            decoration: InputDecoration(labelText: 'Paciente', hintText: _pacienteId.isEmpty ? 'Escribe el nombre' : 'Paciente elegido'),
          ),
          for (final paciente in coincidencias)
            ListTile(
              dense: true,
              title: Text(paciente.nombreCompleto),
              subtitle: Text(paciente.curp.isEmpty ? paciente.correo : paciente.curp),
              onTap: () => setState(() {
                _pacienteId = paciente.id;
                _paciente.text = paciente.nombreCompleto;
              }),
            ),
          const SizedBox(height: 8),
          TextField(controller: _especialidad, decoration: const InputDecoration(labelText: 'Especialidad destino')),
          if (_tipo == 'referencia') ...[
            const SizedBox(height: 8),
            TextField(
              controller: _sede,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Hospital destino o unidad externa'),
            ),
            for (final hospital in sedes)
              ListTile(
                dense: true,
                title: Text(hospital.nombre),
                onTap: () => setState(() => _sede.text = hospital.nombre),
              ),
          ],
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Urgente'),
            value: _urgente,
            onChanged: (valor) => setState(() => _urgente = valor),
          ),
          TextField(controller: _motivo, decoration: const InputDecoration(labelText: 'Motivo')),
          const SizedBox(height: 8),
          TextField(controller: _resumen, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Resumen clínico')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _guardando ? null : () => _guardar(store),
            child: Text(_guardando ? 'Enviando...' : 'Enviar solicitud'),
          ),
        ],
      ),
    );
  }

  Future<void> _guardar(ConsultorioStore store) async {
    setState(() => _guardando = true);
    String hospitalId = '';
    if (_tipo == 'referencia') {
      for (final hospital in store.hospitales) {
        if (limpio(hospital.nombre) == limpio(_sede.text)) hospitalId = hospital.id;
      }
    }
    final ok = await store.solicitarReferencia(
      tipo: _tipo,
      pacienteId: _pacienteId,
      especialidad: _especialidad.text,
      motivo: _motivo.text,
      resumen: _resumen.text,
      hospitalDestinoId: hospitalId,
      unidadExterna: hospitalId.isEmpty ? _sede.text : '',
      urgencia: _urgente ? 'urgente' : 'ordinaria',
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Solicitud enviada.' : (store.error ?? 'No se pudo enviar.'))));
    if (ok) Navigator.pop(context);
  }
}

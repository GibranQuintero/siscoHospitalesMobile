import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class CirugiasScreen extends StatefulWidget {
  const CirugiasScreen({super.key});

  @override
  State<CirugiasScreen> createState() => _CirugiasScreenState();
}

class _CirugiasScreenState extends State<CirugiasScreen> {
  final _notas = <String, TextEditingController>{};
  final _complicaciones = <String, TextEditingController>{};
  final _fechas = <String, TextEditingController>{};
  var _ocupado = '';

  @override
  void dispose() {
    for (final campo in [..._notas.values, ..._complicaciones.values, ..._fechas.values]) {
      campo.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final visibles = store.cirugias.where((cirugia) => cirugia.estatus != 'cerrada' && cirugia.estatus != 'cancelada').toList();
    return RefreshIndicator(
      color: azul,
      onRefresh: store.cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Cirugías', style: TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            store.demostracion
                ? 'Recorrido de prueba. La nota no sale de este teléfono.'
                : 'Cuando el procedimiento ya se hizo, la nota queda en la cirugía. La programación sigue en el escritorio.',
            style: const TextStyle(color: suave, height: 1.35),
          ),
          if (store.error != null) ...[
            const SizedBox(height: 8),
            Text(store.error!, style: const TextStyle(color: aviso, height: 1.35)),
          ],
          const SizedBox(height: 14),
          if (store.cargando && visibles.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: CircularProgressIndicator()))
          else if (visibles.isEmpty)
            const AvisoVacio(texto: 'No hay cirugías pendientes de nota.')
          else
            for (final cirugia in visibles)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Tarjeta(
                  cirugia: cirugia,
                  store: store,
                  fecha: _fecha(cirugia),
                  nota: _campo(_notas, cirugia.id, cirugia.notaQuirurgica),
                  complicaciones: _campo(_complicaciones, cirugia.id, cirugia.complicaciones),
                  ocupado: _ocupado == cirugia.id,
                  onGuardar: cirugia.puedeCerrarNota ? () => _guardar(store, cirugia) : null,
                ),
              ),
        ],
      ),
    );
  }

  TextEditingController _campo(Map<String, TextEditingController> mapa, String id, String inicial) {
    return mapa.putIfAbsent(id, () => TextEditingController(text: inicial));
  }

  TextEditingController _fecha(CirugiaCampo cirugia) {
    return _fechas.putIfAbsent(cirugia.id, () => TextEditingController(text: cirugia.fechaProgramada.isEmpty ? _ahora() : cirugia.fechaProgramada));
  }

  Future<void> _guardar(ConsultorioStore store, CirugiaCampo cirugia) async {
    final nota = _campo(_notas, cirugia.id, '').text.trim();
    final fecha = _fecha(cirugia).text.trim();
    if (fecha.isEmpty || nota.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escribe la fecha y la nota quirúrgica.')));
      return;
    }
    setState(() => _ocupado = cirugia.id);
    final ok = await store.realizarCirugia(cirugia.id, fecha: fecha, nota: nota, complicaciones: _campo(_complicaciones, cirugia.id, '').text);
    if (!mounted) return;
    setState(() => _ocupado = '');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Nota quirúrgica guardada.' : (store.error ?? 'No se pudo guardar la cirugía.'))));
  }

  String _ahora() {
    final momento = DateTime.now();
    String dos(int valor) => valor.toString().padLeft(2, '0');
    return '${momento.year}-${dos(momento.month)}-${dos(momento.day)}T${dos(momento.hour)}:${dos(momento.minute)}';
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.cirugia,
    required this.store,
    required this.fecha,
    required this.nota,
    required this.complicaciones,
    required this.ocupado,
    required this.onGuardar,
  });

  final CirugiaCampo cirugia;
  final ConsultorioStore store;
  final TextEditingController fecha;
  final TextEditingController nota;
  final TextEditingController complicaciones;
  final bool ocupado;
  final VoidCallback? onGuardar;

  @override
  Widget build(BuildContext context) {
    final hospital = store.hospitalPorId(cirugia.hospitalId)?.nombre ?? '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.nombrePaciente(cirugia.pacienteId), style: const TextStyle(color: texto, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            [if (cirugia.folio.isNotEmpty) cirugia.folio, etiquetaCirugia(cirugia.estatus), if (hospital.isNotEmpty) hospital].join(' · '),
            style: const TextStyle(color: suave),
          ),
          const SizedBox(height: 6),
          Text(cirugia.concepto.isEmpty ? 'Sin procedimiento' : cirugia.concepto, style: const TextStyle(color: texto)),
          if (onGuardar != null) ...[
            const SizedBox(height: 10),
            TextField(controller: fecha, decoration: const InputDecoration(labelText: 'Fecha realizada')),
            const SizedBox(height: 8),
            TextField(controller: nota, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Nota quirúrgica')),
            const SizedBox(height: 8),
            TextField(controller: complicaciones, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Complicaciones')),
            const SizedBox(height: 10),
            BotonPastilla(texto: ocupado ? 'Guardando...' : 'Registrar realizada', onPressed: ocupado ? null : onGuardar),
          ],
        ],
      ),
    );
  }
}

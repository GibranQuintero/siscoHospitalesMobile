import 'package:flutter/material.dart';

import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class NotaConsultaScreen extends StatefulWidget {
  const NotaConsultaScreen({super.key, required this.consultaId});

  final String consultaId;

  @override
  State<NotaConsultaScreen> createState() => _NotaConsultaScreenState();
}

class _NotaConsultaScreenState extends State<NotaConsultaScreen> {
  late final TextEditingController _motivo;
  late final TextEditingController _diagnostico;
  late final TextEditingController _plan;
  late final TextEditingController _nota;
  late final TextEditingController _medicamento;
  late final TextEditingController _dosis;
  late final TextEditingController _estudio;
  var _guardando = false;
  var _cargada = false;

  @override
  void initState() {
    super.initState();
    _motivo = TextEditingController();
    _diagnostico = TextEditingController();
    _plan = TextEditingController();
    _nota = TextEditingController();
    _medicamento = TextEditingController();
    _dosis = TextEditingController();
    _estudio = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargada) return;
    _cargada = true;
    final consulta = _consulta(ConsultorioScope.of(context));
    _motivo.text = consulta?.motivo ?? '';
    _diagnostico.text = consulta?.diagnostico ?? '';
    _plan.text = consulta?.plan ?? '';
    _nota.text = consulta?.notaClinica ?? '';
  }

  @override
  void dispose() {
    _motivo.dispose();
    _diagnostico.dispose();
    _plan.dispose();
    _nota.dispose();
    _medicamento.dispose();
    _dosis.dispose();
    _estudio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final consulta = _consulta(store);
    return Scaffold(
      appBar: const BarraGradiente(titulo: 'Nota de consulta'),
      body: consulta == null
          ? const AvisoVacio(texto: 'Esta consulta ya no está en el consultorio.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(store.nombrePaciente(consulta.pacienteId), style: const TextStyle(color: marino, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'Motivo, diagnóstico, plan y nota. Si agregas un medicamento o un estudio, se suman a los que ya tiene la consulta.',
                  style: TextStyle(color: suave, height: 1.35),
                ),
                const SizedBox(height: 12),
                TextField(controller: _motivo, decoration: const InputDecoration(labelText: 'Motivo')),
                const SizedBox(height: 8),
                TextField(controller: _diagnostico, decoration: const InputDecoration(labelText: 'Diagnóstico')),
                const SizedBox(height: 8),
                TextField(controller: _plan, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Plan')),
                const SizedBox(height: 8),
                TextField(controller: _nota, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Nota clínica')),
                const SizedBox(height: 12),
                TextField(controller: _medicamento, decoration: const InputDecoration(labelText: 'Medicamento nuevo')),
                const SizedBox(height: 8),
                TextField(controller: _dosis, decoration: const InputDecoration(labelText: 'Dosis')),
                const SizedBox(height: 8),
                TextField(controller: _estudio, decoration: const InputDecoration(labelText: 'Estudio nuevo')),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _guardando ? null : () => _guardar(store),
                  child: Text(_guardando ? 'Guardando...' : 'Guardar nota'),
                ),
                const SizedBox(height: 20),
                Text(
                  consulta.firmaVigente ? 'Receta firmada. Folio ${consulta.folioReceta}.' : 'La firma usa tu contraseña de SISCO y congela la receta.',
                  style: const TextStyle(color: suave, height: 1.35),
                ),
                const SizedBox(height: 8),
                if (consulta.firmaVigente)
                  OutlinedButton(onPressed: _guardando ? null : () => _cancelarFirma(store), child: const Text('Cancelar firma'))
                else
                  FilledButton(onPressed: _guardando ? null : () => _firmar(store), child: const Text('Firmar receta')),
              ],
            ),
    );
  }

  Future<void> _guardar(ConsultorioStore store) async {
    setState(() => _guardando = true);
    final ok = await store.guardarNotaConsulta(
      consultaId: widget.consultaId,
      motivo: _motivo.text,
      diagnostico: _diagnostico.text,
      plan: _plan.text,
      nota: _nota.text,
      medicamento: _medicamento.text,
      dosis: _dosis.text,
      estudio: _estudio.text,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    final mensaje = ok ? (store.demostracion ? 'Nota guardada en este teléfono.' : 'Nota guardada en la consulta.') : (store.error ?? 'No se pudo guardar la nota.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _firmar(ConsultorioStore store) async {
    final clave = await _pedirClave(titulo: 'Firmar receta', accion: 'Firmar');
    if (clave == null || !mounted) return;
    setState(() => _guardando = true);
    final folio = await store.firmarReceta(widget.consultaId, clave);
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(folio == null ? (store.error ?? 'No se pudo firmar.') : 'Receta firmada. Folio $folio.')));
  }

  Future<void> _cancelarFirma(ConsultorioStore store) async {
    final motivo = TextEditingController();
    final clave = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Cancelar firma'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: motivo, decoration: const InputDecoration(labelText: 'Motivo')),
            TextField(controller: clave, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña de SISCO')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexto, false), child: const Text('Cerrar')),
          FilledButton(onPressed: () => Navigator.pop(contexto, true), child: const Text('Cancelar firma')),
        ],
      ),
    );
    final causa = motivo.text;
    final contrasena = clave.text;
    motivo.dispose();
    clave.dispose();
    if (ok != true || !mounted) return;
    setState(() => _guardando = true);
    final lista = await store.cancelarFirma(widget.consultaId, contrasena, causa);
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lista ? 'Firma cancelada. Puedes corregir la receta y firmarla de nuevo.' : (store.error ?? 'No se pudo cancelar.'))));
  }

  Future<String?> _pedirClave({required String titulo, required String accion}) async {
    final clave = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(titulo),
        content: TextField(controller: clave, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña de SISCO')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexto, false), child: const Text('Cerrar')),
          FilledButton(onPressed: () => Navigator.pop(contexto, true), child: Text(accion)),
        ],
      ),
    );
    final texto = clave.text;
    clave.dispose();
    if (ok != true) return null;
    return texto;
  }

  ConsultaClinica? _consulta(ConsultorioStore store) {
    for (final consulta in store.consultas) {
      if (consulta.id == widget.consultaId) return consulta;
    }
    return null;
  }
}

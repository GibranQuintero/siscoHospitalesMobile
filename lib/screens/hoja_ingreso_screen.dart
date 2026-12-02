import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/consultorio.dart';
import '../models/hoja_ingreso.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class HojaIngresoScreen extends StatefulWidget {
  const HojaIngresoScreen({
    super.key,
    required this.traslado,
    required this.paciente,
    required this.sexo,
    required this.nacimiento,
    required this.alergiasPaciente,
    required this.ambulancia,
    required this.destino,
  });

  final TrasladoCampo traslado;
  final String paciente;
  final String sexo;
  final String nacimiento;
  final String alergiasPaciente;
  final String ambulancia;
  final String destino;

  @override
  State<HojaIngresoScreen> createState() => _HojaIngresoScreenState();
}

class _HojaIngresoScreenState extends State<HojaIngresoScreen> {
  final _campos = <String, TextEditingController>{};
  var _guardando = false;

  @override
  void initState() {
    super.initState();
    final hoja = widget.traslado.hoja;
    _poner('paramedico', hoja.paramedico);
    _poner('conciencia', hoja.conciencia);
    _poner('ta', hoja.ta);
    _poner('fc', hoja.fc);
    _poner('fr', hoja.fr);
    _poner('temperatura', hoja.temperatura);
    _poner('spo2', hoja.spo2);
    _poner('glucosa', hoja.glucosa);
    _poner('glasgow', hoja.glasgow);
    _poner('alergias', hoja.alergias.isNotEmpty ? hoja.alergias : widget.alergiasPaciente);
    _poner('medicamentos', hoja.medicamentos);
    _poner('procedimientos', hoja.procedimientos);
    _poner('hallazgos', hoja.hallazgos);
    _poner('impresion', hoja.impresion);
  }

  void _poner(String clave, String valor) => _campos[clave] = TextEditingController(text: valor);

  @override
  void dispose() {
    for (final campo in _campos.values) {
      campo.dispose();
    }
    super.dispose();
  }

  String _texto(String clave) => _campos[clave]?.text.trim() ?? '';

  HojaIngreso _hoja() {
    return HojaIngreso(
      paramedico: _texto('paramedico'),
      conciencia: _texto('conciencia'),
      ta: _texto('ta'),
      fc: _texto('fc'),
      fr: _texto('fr'),
      temperatura: _texto('temperatura'),
      spo2: _texto('spo2'),
      glucosa: _texto('glucosa'),
      glasgow: _texto('glasgow'),
      alergias: _texto('alergias'),
      medicamentos: _texto('medicamentos'),
      procedimientos: _texto('procedimientos'),
      hallazgos: _texto('hallazgos'),
      impresion: _texto('impresion'),
    );
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    final ok = await ConsultorioScope.of(context).guardarHojaIngreso(widget.traslado.id, _hoja());
    if (!mounted) return;
    setState(() => _guardando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Hoja de ingreso guardada.' : 'No se pudo guardar la hoja.')));
  }

  @override
  Widget build(BuildContext context) {
    final hoja = _hoja();
    final traslado = widget.traslado;
    return Scaffold(
      backgroundColor: fondo,
      appBar: BarraGradiente(
        titulo: 'Hoja de ingreso',
        actions: [
          IconButton(tooltip: 'Volver', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          const Text('La llena el paramédico al recoger al paciente. Esta es la hoja que se entrega en el hospital.', style: TextStyle(color: suave, height: 1.35)),
          const SizedBox(height: 14),
          _Campo(control: _campos['paramedico']!, etiqueta: 'Paramédico', alCambiar: _refrescar),
          _Campo(control: _campos['conciencia']!, etiqueta: 'Estado de conciencia', pista: 'Consciente, somnoliento, inconsciente', alCambiar: _refrescar),
          Row(
            children: [
              Expanded(child: _Campo(control: _campos['ta']!, etiqueta: 'TA', pista: '120/80', alCambiar: _refrescar)),
              const SizedBox(width: 8),
              Expanded(child: _Campo(control: _campos['fc']!, etiqueta: 'FC', alCambiar: _refrescar)),
              const SizedBox(width: 8),
              Expanded(child: _Campo(control: _campos['fr']!, etiqueta: 'FR', alCambiar: _refrescar)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _Campo(control: _campos['temperatura']!, etiqueta: 'Temp.', alCambiar: _refrescar)),
              const SizedBox(width: 8),
              Expanded(child: _Campo(control: _campos['spo2']!, etiqueta: 'SpO2', alCambiar: _refrescar)),
              const SizedBox(width: 8),
              Expanded(child: _Campo(control: _campos['glucosa']!, etiqueta: 'Glucosa', alCambiar: _refrescar)),
            ],
          ),
          _Campo(control: _campos['glasgow']!, etiqueta: 'Glasgow', pista: '15', alCambiar: _refrescar),
          _Campo(control: _campos['alergias']!, etiqueta: 'Alergias', alCambiar: _refrescar),
          _Campo(control: _campos['hallazgos']!, etiqueta: 'Hallazgos', lineas: 3, alCambiar: _refrescar),
          _Campo(control: _campos['medicamentos']!, etiqueta: 'Medicamentos aplicados', lineas: 2, alCambiar: _refrescar),
          _Campo(control: _campos['procedimientos']!, etiqueta: 'Procedimientos', lineas: 2, alCambiar: _refrescar),
          _Campo(control: _campos['impresion']!, etiqueta: 'Impresión del paramédico', alCambiar: _refrescar),
          const SizedBox(height: 8),
          BotonPastilla(texto: _guardando ? 'Guardando…' : 'Guardar hoja de ingreso', expandir: true, onPressed: _guardando ? null : _guardar),
          const SizedBox(height: 18),
          _Documento(
            folio: traslado.folio,
            fecha: fechaCorta(DateTime.now()),
            paciente: widget.paciente,
            sexo: widget.sexo,
            nacimiento: widget.nacimiento,
            lugar: [traslado.direccion, traslado.referencia].where((parte) => parte.trim().isNotEmpty).join(' · '),
            motivo: traslado.motivo,
            ambulancia: widget.ambulancia,
            destino: widget.destino,
            hoja: hoja,
          ),
        ],
      ),
    );
  }

  void _refrescar() => setState(() {});
}

class _Campo extends StatelessWidget {
  const _Campo({required this.control, required this.etiqueta, required this.alCambiar, this.pista, this.lineas = 1});

  final TextEditingController control;
  final String etiqueta;
  final String? pista;
  final int lineas;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: control,
        minLines: lineas,
        maxLines: lineas,
        decoration: InputDecoration(labelText: etiqueta, hintText: pista),
        onChanged: (_) => alCambiar(),
      ),
    );
  }
}

class _Documento extends StatelessWidget {
  const _Documento({
    required this.folio,
    required this.fecha,
    required this.paciente,
    required this.sexo,
    required this.nacimiento,
    required this.lugar,
    required this.motivo,
    required this.ambulancia,
    required this.destino,
    required this.hoja,
  });

  final String folio;
  final String fecha;
  final String paciente;
  final String sexo;
  final String nacimiento;
  final String lugar;
  final String motivo;
  final String ambulancia;
  final String destino;
  final HojaIngreso hoja;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: linea)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('HOJA DE INGRESO HOSPITALARIO', style: TextStyle(color: azul, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 4),
          Text(folio.isEmpty ? 'Sin folio' : folio, style: const TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(fecha, style: const TextStyle(color: suave)),
          const SizedBox(height: 12),
          _Renglon('Paciente', paciente),
          _Renglon('Sexo', sexo),
          _Renglon('Nacimiento', nacimiento),
          _Renglon('Recogido en', lugar),
          _Renglon('Motivo', motivo),
          _Renglon('Ambulancia de', ambulancia),
          _Renglon('Hospital que recibe', destino),
          _Renglon('Paramédico', hoja.paramedico),
          _Renglon('Estado', hoja.conciencia),
          _Renglon('Signos vitales', hoja.signos),
          _Renglon('Alergias', hoja.alergias),
          _Renglon('Hallazgos', hoja.hallazgos),
          _Renglon('Medicamentos', hoja.medicamentos),
          _Renglon('Procedimientos', hoja.procedimientos),
          _Renglon('Impresión', hoja.impresion),
          const SizedBox(height: 8),
          const Text('La nota de ingreso del médico tratante se completa en el servicio.', style: TextStyle(color: suave, fontSize: 12, height: 1.35)),
        ],
      ),
    );
  }
}

class _Renglon extends StatelessWidget {
  const _Renglon(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    if (valor.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: marino, fontSize: 14, height: 1.3),
          children: [
            TextSpan(text: '$etiqueta. ', style: const TextStyle(color: suave, fontWeight: FontWeight.w700)),
            TextSpan(text: valor),
          ],
        ),
      ),
    );
  }
}

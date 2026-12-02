import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../camara.dart';
import '../formato.dart';
import '../models/consultorio.dart';
import '../services/lectura_qr.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import 'expediente_screen.dart';
import 'recepcion_llegadas_screen.dart';

class PantallaCodigo extends StatelessWidget {
  const PantallaCodigo({
    super.key,
    required this.titulo,
    required this.detalle,
    required this.codigo,
    required this.pie,
  });

  final String titulo;
  final String detalle;
  final String codigo;
  final String pie;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: encabezado,
        foregroundColor: Colors.white,
        title: const Text('Identificación'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            children: [
              Text(titulo, textAlign: TextAlign.center, style: const TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
              if (detalle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(detalle, textAlign: TextAlign.center, style: const TextStyle(color: suave)),
              ],
              const Spacer(),
              QrImageView(
                data: codigo,
                size: 280,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: marino),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: marino),
              ),
              const Spacer(),
              Text(pie, textAlign: TextAlign.center, style: const TextStyle(color: gris, height: 1.35)),
            ],
          ),
        ),
      ),
    );
  }
}

class LectorQrScreen extends StatefulWidget {
  const LectorQrScreen({super.key});

  @override
  State<LectorQrScreen> createState() => _LectorQrScreenState();
}

class _LectorQrScreenState extends State<LectorQrScreen> {
  final _codigo = TextEditingController();
  late final MobileScannerController _camara;
  var _entregado = false;
  var _abriendo = false;
  var _lectorPedido = false;

  @override
  void initState() {
    super.initState();
    _camara = MobileScannerController(
      autoStart: false,
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrir());
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
    _camara.dispose();
  }

  Future<void> _abrir() async {
    if (!mounted || _abriendo) return;
    _abriendo = true;
    final permitida = await asegurarCamara(context);
    if (!mounted) return;
    if (!permitida) {
      _camara.value = _camara.value.copyWith(
        isInitialized: true,
        isRunning: false,
        error: const MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied),
      );
      _abriendo = false;
      return;
    }
    _camara.value = _camara.value.copyWith(isInitialized: false, isRunning: false);
    try {
      await _camara.start().timeout(const Duration(seconds: 15));
    } catch (_) {
      if (mounted && _camara.value.error == null) {
        _camara.value = _camara.value.copyWith(
          isInitialized: true,
          isRunning: false,
          error: const MobileScannerException(errorCode: MobileScannerErrorCode.genericError),
        );
      }
      if (mounted && !_lectorPedido) {
        _lectorPedido = true;
        await _lector();
      }
    } finally {
      _abriendo = false;
    }
  }

  String _fallo(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'La cámara sigue apagada. En Ajustes, Permisos, enciende Cámara y pulsa Reintentar.';
      case MobileScannerErrorCode.unsupported:
        return 'Este teléfono no puede leer códigos con la cámara. Escríbelo abajo.';
      default:
        return 'La vista interna no arrancó. Activa el lector de QR y apunta al código.';
    }
  }

  Future<void> _lector({bool fotoSiFalta = false}) async {
    try {
      final valor = await leerQrConLector();
      if (!mounted || valor == null || valor.trim().isEmpty) return;
      _entregar(valor);
    } on LectorQrNoDisponible {
      if (!mounted) return;
      if (fotoSiFalta) {
        await _foto();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Este teléfono no abrió el lector de QR. Toma una foto del código.')));
    }
  }

  Future<void> _foto() async {
    final ruta = await tomarFotoConCamara();
    if (!mounted) return;
    if (ruta == null || ruta.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se abrió la cámara del teléfono.')));
      return;
    }
    try {
      final captura = await _camara.analyzeImage(ruta);
      final valor = captura == null || captura.barcodes.isEmpty ? null : captura.barcodes.first.rawValue;
      if (!mounted) return;
      if (valor == null || valor.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se encontró un código en la foto. Acércala y toma otra.')));
        return;
      }
      _entregar(valor);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo leer esa foto.')));
    }
  }

  void _entregar(String valor) {
    final texto = valor.trim();
    if (_entregado || texto.isEmpty || !mounted) return;
    _entregado = true;
    Navigator.pop(context, texto);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,
      appBar: AppBar(
        backgroundColor: encabezado,
        foregroundColor: Colors.white,
        title: const Text('Leer código'),
      ),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _camara,
              onDetect: (captura) {
                final valor = captura.barcodes.isEmpty ? null : captura.barcodes.first.rawValue;
                if (valor != null) _entregar(valor);
              },
              errorBuilder: (context, error, child) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_fallo(error), textAlign: TextAlign.center, style: const TextStyle(color: marino, height: 1.35)),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: () => _lector(fotoSiFalta: true), child: const Text('Activar lector de QR')),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _foto, child: const Text('Tomar foto del código')),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Apunta al código del derechohabiente, de la receta o del estudio.',
                  style: TextStyle(color: suave, height: 1.35),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _codigo,
                  decoration: const InputDecoration(hintText: 'O escribe el código'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: _entregar,
                ),
                const SizedBox(height: 10),
                FilledButton(onPressed: () => _entregar(_codigo.text), child: const Text('Usar este código')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> aplicarLectura(BuildContext context, ConsultorioStore store, HallazgoQr hallazgo) async {
  final paciente = hallazgo.paciente;
  if (paciente == null) {
    _aviso(context, hallazgo.aviso.isEmpty ? 'Ese código no está en este contrato.' : hallazgo.aviso);
    return;
  }
  switch (store.modulo) {
    case ModuloApp.doctor:
      final visible = store.pacientesVisibles.any((item) => item.id == paciente.id);
      if (visible) {
        abrirExpediente(context, paciente.id);
        return;
      }
      await _dialogo(
        context,
        paciente.nombreCompleto,
        'Expediente ${paciente.id}. Su atención está con otro profesional de este contrato.',
      );
    case ModuloApp.farmacia:
      final receta = hallazgo.consulta != null && hallazgo.consulta!.medicamentos.isNotEmpty ? hallazgo.consulta! : null;
      store.enfocarQr(pacienteId: paciente.id, consultaId: receta?.id ?? '');
      final propias = store.consultas.where((consulta) => consulta.pacienteId == paciente.id && consulta.medicamentos.isNotEmpty).length;
      _aviso(context, receta != null ? 'Receta de ${paciente.nombreCompleto}' : propias == 0 ? '${paciente.nombreCompleto} no tiene recetas en este contrato.' : 'Recetas de ${paciente.nombreCompleto}');
    case ModuloApp.laboratorio:
      final orden = hallazgo.orden;
      store.enfocarQr(pacienteId: paciente.id, consultaId: hallazgo.consulta?.id ?? '', ordenId: orden?.id ?? '');
      final propias = store.consultas.where((consulta) => consulta.pacienteId == paciente.id).fold<int>(0, (total, consulta) => total + consulta.ordenes.length);
      _aviso(
        context,
        orden != null ? '${orden.concepto} · ${paciente.nombreCompleto}' : propias == 0 ? '${paciente.nombreCompleto} no tiene estudios en este contrato.' : 'Estudios de ${paciente.nombreCompleto}',
      );
    case ModuloApp.recepcion:
      final hoy = store.citasDelDia(DateTime.now()).where((cita) => cita.pacienteId == paciente.id).toList();
      if (hoy.length == 1) {
        mostrarFichaRecepcion(context, hoy.first, paciente);
        return;
      }
      if (hoy.length > 1) {
        await _elegirCita(context, paciente, hoy);
        return;
      }
      await _dialogo(context, paciente.nombreCompleto, 'Expediente ${paciente.id}. Hoy no tiene cita en la agenda.');
    case ModuloApp.admin:
      final hoy = store.citasDelDia(DateTime.now()).where((cita) => cita.pacienteId == paciente.id).toList();
      final citas = hoy.isEmpty
          ? 'Hoy no tiene cita en la agenda.'
          : hoy.map((cita) => '${cita.inicio == null ? '' : horaDe(cita.inicio!)} ${cita.motivo}'.trim()).join('\n');
      await _dialogo(context, paciente.nombreCompleto, 'Expediente ${paciente.id}\n${paciente.telefono}\n$citas');
    default:
      _aviso(context, hallazgo.aviso.isEmpty ? paciente.nombreCompleto : hallazgo.aviso);
  }
}

void _aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
}

Future<void> _dialogo(BuildContext context, String titulo, String detalle) {
  return showDialog<void>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: Text(titulo),
      content: Text(detalle),
      actions: [FilledButton(onPressed: () => Navigator.pop(contexto), child: const Text('Cerrar'))],
    ),
  );
}

Future<void> _elegirCita(BuildContext context, Paciente paciente, List<Cita> citas) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: fondo,
    showDragHandle: true,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(paciente.nombreCompleto, style: const TextStyle(color: marino, fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          for (final cita in citas)
            ListTile(
              title: Text(cita.inicio == null ? 'Sin hora' : horaDe(cita.inicio!)),
              subtitle: Text(cita.motivo.isEmpty ? cita.clinica : cita.motivo),
              onTap: () {
                Navigator.pop(sheet);
                mostrarFichaRecepcion(context, cita, paciente);
              },
            ),
        ],
      ),
    ),
  );
}

import 'dart:convert';

import '../formato.dart';
import '../models/consultorio.dart';
import '../models/tarjeta_derechohabiente.dart';

class FocoQr {
  const FocoQr({required this.sello, this.pacienteId = '', this.consultaId = '', this.ordenId = ''});

  final int sello;
  final String pacienteId;
  final String consultaId;
  final String ordenId;
}

class HallazgoQr {
  const HallazgoQr({this.paciente, this.consulta, this.orden, this.aviso = ''});

  final Paciente? paciente;
  final ConsultaClinica? consulta;
  final OrdenEstudio? orden;
  final String aviso;
}

String codigoPaciente(Paciente paciente) => TarjetaDerechohabiente.de(paciente).codigoIdentificacion;

String codigoReceta(ConsultaClinica consulta) {
  final folio = consulta.folioReceta.isEmpty ? consulta.id : consulta.folioReceta;
  return jsonEncode({'v': 1, 't': 'R', 'id': consulta.pacienteId, 'f': folio});
}

String codigoEstudio(String pacienteId, OrdenEstudio orden) {
  return jsonEncode({'v': 1, 't': 'E', 'id': pacienteId, 'o': orden.id});
}

HallazgoQr interpretarCodigo(
  String crudo, {
  required List<Paciente> pacientes,
  required List<ConsultaClinica> consultas,
}) {
  final texto = crudo.trim();
  if (texto.isEmpty) return const HallazgoQr(aviso: 'El código está vacío.');
  if (texto.toUpperCase().startsWith('SOMGPAGO|')) {
    return const HallazgoQr(aviso: 'Ese código es de pago. Pide la identificación del derechohabiente.');
  }
  if (texto.startsWith('{')) {
    final delConsultorio = _leerJson(texto, pacientes, consultas);
    if (delConsultorio != null) return delConsultorio;
  }

  final partes = texto.split('|').map((parte) => parte.trim()).where((parte) => parte.isNotEmpty).toList();
  if (partes.length >= 2 && partes.first.toUpperCase() == 'SISCO') {
    final marca = partes[1].toUpperCase();
    if (marca == 'RX' && partes.length >= 3) {
      final consulta = _buscarReceta(partes[2], consultas);
      if (consulta == null) return const HallazgoQr(aviso: 'Esa receta no está en este contrato.');
      return HallazgoQr(paciente: _buscarPersona(consulta.pacienteId, pacientes), consulta: consulta);
    }
    if ((marca == 'LB' || marca == 'GB' || marca == 'ORD') && partes.length >= 3) {
      final par = _buscarOrden(partes[2], consultas);
      if (par == null) return const HallazgoQr(aviso: 'Ese estudio no está en este contrato.');
      return HallazgoQr(paciente: _buscarPersona(par.$1.pacienteId, pacientes), consulta: par.$1, orden: par.$2);
    }
    final paciente = _buscarPersona(partes[1], pacientes) ?? (partes.length > 2 ? _buscarPersona(partes[2], pacientes) : null);
    if (paciente == null) return const HallazgoQr(aviso: 'Ese derechohabiente no está en este contrato.');
    return HallazgoQr(paciente: paciente);
  }
  if (partes.length >= 2 && partes.first.toUpperCase() == 'SOMG') {
    final paciente = _buscarPersona(partes[1], pacientes);
    if (paciente == null) return const HallazgoQr(aviso: 'Ese derechohabiente no está en este contrato.');
    return HallazgoQr(paciente: paciente);
  }

  final receta = _buscarReceta(texto, consultas);
  if (receta != null) return HallazgoQr(paciente: _buscarPersona(receta.pacienteId, pacientes), consulta: receta);
  final orden = _buscarOrden(texto, consultas);
  if (orden != null) return HallazgoQr(paciente: _buscarPersona(orden.$1.pacienteId, pacientes), consulta: orden.$1, orden: orden.$2);
  final paciente = _buscarPersona(texto, pacientes);
  if (paciente != null) return HallazgoQr(paciente: paciente);
  final consulta = _buscarConsulta(texto, consultas);
  if (consulta != null) return HallazgoQr(paciente: _buscarPersona(consulta.pacienteId, pacientes), consulta: consulta);
  return const HallazgoQr(aviso: 'Ese código no corresponde a un derechohabiente, una receta o un estudio de este contrato.');
}

HallazgoQr? _leerJson(String texto, List<Paciente> pacientes, List<ConsultaClinica> consultas) {
  Object? cuerpo;
  try {
    cuerpo = jsonDecode(texto);
  } catch (_) {
    return null;
  }
  if (cuerpo is! Map) return null;
  final tipo = cadena(cuerpo['t']).toUpperCase();
  final id = cadena(cuerpo['id']);
  if (tipo == 'R') {
    final folio = cadena(cuerpo['f']);
    final consulta = _buscarReceta(folio, consultas) ?? _buscarConsulta(folio, consultas);
    if (consulta == null) return const HallazgoQr(aviso: 'Esa receta no está en este contrato.');
    return HallazgoQr(paciente: _buscarPersona(consulta.pacienteId, pacientes) ?? _buscarPersona(id, pacientes), consulta: consulta);
  }
  if (tipo == 'E') {
    final par = _buscarOrden(cadena(cuerpo['o']), consultas);
    if (par == null) return const HallazgoQr(aviso: 'Ese estudio no está en este contrato.');
    return HallazgoQr(paciente: _buscarPersona(par.$1.pacienteId, pacientes) ?? _buscarPersona(id, pacientes), consulta: par.$1, orden: par.$2);
  }
  if (tipo == 'P' || id.isNotEmpty) {
    final paciente = _buscarPersona(id, pacientes) ?? _pacienteDesdeQr(cuerpo, id);
    if (paciente == null) return const HallazgoQr(aviso: 'Ese derechohabiente no está en este contrato.');
    return HallazgoQr(paciente: paciente);
  }
  return null;
}

/// Arma la ficha con lo que trae el QR cuando el expediente no está en este teléfono.
Paciente? _pacienteDesdeQr(Map cuerpo, String id) {
  final nombre = cadena(cuerpo['nombre']);
  final apellido = cadena(cuerpo['apellido']);
  if (nombre.isEmpty && apellido.isEmpty && cadena(cuerpo['curp']).isEmpty) return null;
  final alergias = cadena(cuerpo['alergias']).split(',').map((parte) => parte.trim()).where((parte) => parte.isNotEmpty).toList();
  final seguros = <SeguroPaciente>[];
  final aseguradora = cadena(cuerpo['aseguradora']);
  final poliza = cadena(cuerpo['poliza']);
  if (aseguradora.isNotEmpty || poliza.isNotEmpty) {
    seguros.add(SeguroPaciente(
      aseguradora: aseguradora,
      afiliado: cadena(cuerpo['afiliado']),
      certificado: poliza,
      vigenciaHasta: '',
    ));
  }
  final contactos = <ContactoEmergencia>[];
  final emergencia = cadena(cuerpo['emergencia']);
  if (emergencia.isNotEmpty) {
    final partes = emergencia.split('·');
    contactos.add(ContactoEmergencia(
      nombre: partes.first.trim(),
      parentesco: '',
      telefono: partes.length > 1 ? partes.sublist(1).join('·').trim() : '',
    ));
  }
  return Paciente(
    id: id,
    nombre: nombre,
    apellido: apellido,
    segundoApellido: cadena(cuerpo['segundoApellido']),
    alias: '',
    curp: cadena(cuerpo['curp']),
    telefono: cadena(cuerpo['telefono']),
    correo: '',
    sexo: cadena(cuerpo['sexo']),
    fechaNacimiento: cadena(cuerpo['nacimiento']),
    tipoSangre: cadena(cuerpo['sangre']),
    direccion: '',
    ocupacion: '',
    alergias: alergias,
    seguros: seguros,
    contactos: contactos,
  );
}

Paciente? _buscarPersona(String token, List<Paciente> pacientes) {
  final buscado = token.trim();
  if (buscado.isEmpty) return null;
  for (final paciente in pacientes) {
    if (paciente.id == buscado) return paciente;
  }
  final normal = limpio(buscado);
  for (final paciente in pacientes) {
    if (paciente.afiliacion.isNotEmpty && limpio(paciente.afiliacion) == normal) return paciente;
    for (final seguro in paciente.seguros) {
      if (limpio(seguro.certificado) == normal || limpio(seguro.afiliado) == normal) return paciente;
    }
  }
  return null;
}

ConsultaClinica? _buscarReceta(String token, List<ConsultaClinica> consultas) {
  final buscado = token.trim();
  final normal = limpio(buscado);
  if (normal.isEmpty) return null;
  for (final consulta in consultas) {
    if (consulta.folioReceta.isNotEmpty && limpio(consulta.folioReceta) == normal) return consulta;
  }
  for (final consulta in consultas) {
    if (consulta.id == buscado && consulta.medicamentos.isNotEmpty) return consulta;
  }
  return null;
}

(ConsultaClinica, OrdenEstudio)? _buscarOrden(String token, List<ConsultaClinica> consultas) {
  final buscado = token.trim();
  final normal = limpio(buscado);
  if (normal.isEmpty) return null;
  for (final consulta in consultas) {
    for (final orden in consulta.ordenes) {
      if (orden.id == buscado || (orden.folio.isNotEmpty && limpio(orden.folio) == normal)) {
        return (consulta, orden);
      }
    }
  }
  return null;
}

ConsultaClinica? _buscarConsulta(String token, List<ConsultaClinica> consultas) {
  final buscado = token.trim();
  if (buscado.isEmpty) return null;
  for (final consulta in consultas) {
    if (consulta.id == buscado) return consulta;
  }
  return null;
}

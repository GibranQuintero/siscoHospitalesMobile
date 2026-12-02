import 'dart:convert';

import 'consultorio.dart';

/// Credencial virtual del paciente para identificarse en caja y recepción.
class TarjetaDerechohabiente {
  const TarjetaDerechohabiente({
    required this.titular,
    required this.numero,
    required this.expediente,
    required this.plan,
    required this.vigenciaHasta,
    required this.estado,
    this.aseguradora = '',
    this.afiliado = '',
    this.tipoSangre = '',
    this.alergias = '',
    this.emergencia = '',
    this.fechaNacimiento = '',
    this.sexo = '',
    this.nombre = '',
    this.apellido = '',
    this.segundoApellido = '',
    this.curp = '',
    this.telefono = '',
  });

  final String titular;
  final String numero;
  final String expediente;
  final String plan;
  final String vigenciaHasta;

  /// `vigente`, `vencida` o `sin_poliza`.
  final String estado;

  /// Aseguradora tal como viene en la ficha (vacía si no tiene póliza).
  final String aseguradora;
  final String afiliado;
  final String tipoSangre;
  final String alergias;

  /// Primer contacto de emergencia: "Nombre · teléfono".
  final String emergencia;
  final String fechaNacimiento;
  final String sexo;
  final String nombre;
  final String apellido;
  final String segundoApellido;
  final String curp;
  final String telefono;

  bool get cubierta => estado == 'vigente';

  /// El mismo JSON que imprime el consultorio: identificación del paciente, no solo el id.
  String get codigoIdentificacion {
    final mapa = <String, Object>{'v': 1, 't': 'P', 'id': expediente};
    void poner(String clave, String valor) {
      final texto = valor.trim();
      if (texto.isNotEmpty) mapa[clave] = texto;
    }

    poner('nombre', nombre.isEmpty ? titular : nombre);
    poner('apellido', apellido);
    poner('segundoApellido', segundoApellido);
    poner('curp', curp);
    poner('nacimiento', fechaNacimiento);
    poner('sexo', sexo);
    poner('sangre', tipoSangre);
    poner('telefono', telefono);
    poner('aseguradora', aseguradora);
    poner('poliza', numero == expediente ? '' : numero);
    poner('afiliado', afiliado);
    poner('emergencia', emergencia);
    poner('alergias', alergias);
    return jsonEncode(mapa);
  }

  factory TarjetaDerechohabiente.de(Paciente paciente, [DateTime? hoy]) {
    final seguro = paciente.seguros.where((item) => item.certificado.isNotEmpty || item.aseguradora.isNotEmpty).firstOrNull;
    final referencia = hoy ?? DateTime.now();
    return TarjetaDerechohabiente(
      titular: paciente.nombreCompleto,
      numero: seguro != null && seguro.certificado.isNotEmpty ? seguro.certificado : paciente.id,
      expediente: paciente.id,
      plan: seguro == null || seguro.aseguradora.isEmpty ? 'Red SISCO' : seguro.aseguradora,
      vigenciaHasta: seguro?.vigenciaHasta ?? '',
      estado: _estado(seguro, referencia),
      aseguradora: seguro?.aseguradora ?? '',
      afiliado: seguro != null && seguro.afiliado.isNotEmpty ? seguro.afiliado : '',
      tipoSangre: paciente.tipoSangre,
      alergias: paciente.alergias.join(', '),
      emergencia: paciente.contactos.isEmpty
          ? ''
          : [paciente.contactos.first.nombre, paciente.contactos.first.telefono].where((x) => x.trim().isNotEmpty).join(' · '),
      fechaNacimiento: paciente.fechaNacimiento,
      sexo: paciente.sexo,
      nombre: paciente.nombre,
      apellido: paciente.apellido,
      segundoApellido: paciente.segundoApellido,
      curp: paciente.curp,
      telefono: paciente.telefono,
    );
  }
}

String etiquetaTarjeta(String estado) {
  switch (estado) {
    case 'vigente':
      return 'Vigente';
    case 'vencida':
      return 'Vencida';
    case 'sin_poliza':
      return 'Sin póliza';
    default:
      return estado;
  }
}

String _estado(SeguroPaciente? seguro, DateTime hoy) {
  if (seguro == null) return 'sin_poliza';
  final vigencia = seguro.vigenciaHasta.trim();
  if (vigencia.isEmpty) return 'vigente';
  final fecha = DateTime.tryParse(vigencia);
  if (fecha == null) return 'vigente';
  final limite = DateTime(fecha.year, fecha.month, fecha.day);
  final dia = DateTime(hoy.year, hoy.month, hoy.day);
  return limite.isBefore(dia) ? 'vencida' : 'vigente';
}

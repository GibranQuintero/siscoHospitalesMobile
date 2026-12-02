import '../formato.dart';
import 'consultorio.dart';

class AgendaMedico {
  const AgendaMedico({
    required this.id,
    required this.medicoId,
    required this.hospitalId,
    required this.dia,
    required this.inicio,
    required this.fin,
    required this.duracionMin,
  });

  final String id;
  final String medicoId;
  final String hospitalId;
  /// 1 = lunes … 7 = domingo, igual que en la web.
  final int dia;
  final String inicio;
  final String fin;
  final int duracionMin;

  factory AgendaMedico.fromJson(Map<String, dynamic> json) {
    final duracion = entero(json['duracionMin']) ?? 30;
    return AgendaMedico(
      id: cadena(json['id']),
      medicoId: cadena(json['medicoId']),
      hospitalId: cadena(json['hospitalId']),
      dia: entero(json['dia']) ?? 0,
      inicio: cadena(json['inicio']),
      fin: cadena(json['fin']),
      duracionMin: duracion <= 0 ? 30 : duracion,
    );
  }
}

class BloqueoAgenda {
  const BloqueoAgenda({
    required this.id,
    required this.clinica,
    required this.inicio,
    required this.fin,
  });

  final String id;
  final String clinica;
  final DateTime? inicio;
  final DateTime? fin;

  factory BloqueoAgenda.fromJson(Map<String, dynamic> json) {
    return BloqueoAgenda(
      id: cadena(json['id']),
      clinica: cadena(json['clinica']),
      inicio: fechaHora(json['inicio']),
      fin: fechaHora(json['fin']),
    );
  }
}

class CuponBeneficio {
  const CuponBeneficio({
    required this.id,
    required this.codigo,
    required this.descripcion,
    required this.porcentaje,
    required this.activo,
  });

  final String id;
  final String codigo;
  final String descripcion;
  final String porcentaje;
  final bool activo;

  factory CuponBeneficio.fromJson(Map<String, dynamic> json) {
    return CuponBeneficio(
      id: cadena(json['id']),
      codigo: cadena(json['codigo']),
      descripcion: cadena(json['descripcion']),
      porcentaje: cadena(json['porcentaje']),
      activo: json['activo'] == null ? true : bandera(json['activo']),
    );
  }
}

class HuecoLibre {
  const HuecoLibre({required this.inicio, required this.fin});

  final DateTime inicio;
  final DateTime fin;
}

/// Huecos libres de un médico en un hospital: su horario menos citas y bloqueos.
List<HuecoLibre> horariosLibres({
  required String medicoId,
  required String hospitalId,
  required String hospitalNombre,
  required List<AgendaMedico> agendas,
  required List<Cita> citas,
  required List<BloqueoAgenda> bloqueos,
  int dias = 14,
  DateTime? ahora,
}) {
  final propias = agendas.where((agenda) => agenda.medicoId == medicoId && agenda.hospitalId == hospitalId && agenda.dia >= 1 && agenda.dia <= 7).toList();
  if (propias.isEmpty) return const [];
  final referencia = ahora ?? DateTime.now();
  final ocupados = <(DateTime, DateTime)>[
    for (final cita in citas)
      if (cita.medicoId == medicoId && cita.estado != 'cancelada' && cita.inicio != null)
        (cita.inicio!, cita.fin ?? cita.inicio!.add(const Duration(minutes: 30))),
    for (final bloqueo in bloqueos)
      if (bloqueo.clinica == hospitalNombre && bloqueo.inicio != null && bloqueo.fin != null) (bloqueo.inicio!, bloqueo.fin!),
  ];
  final salida = <HuecoLibre>[];
  final hoy = DateTime(referencia.year, referencia.month, referencia.day);
  for (var i = 0; i < dias; i++) {
    final fecha = hoy.add(Duration(days: i));
    for (final agenda in propias.where((item) => item.dia == fecha.weekday)) {
      final desde = _minutos(agenda.inicio);
      final hasta = _minutos(agenda.fin);
      for (var minuto = desde; minuto + agenda.duracionMin <= hasta; minuto += agenda.duracionMin) {
        final inicio = DateTime(fecha.year, fecha.month, fecha.day, minuto ~/ 60, minuto % 60);
        final fin = inicio.add(Duration(minutes: agenda.duracionMin));
        final cruza = ocupados.any((rango) => inicio.isBefore(rango.$2) && rango.$1.isBefore(fin));
        if (inicio.isAfter(referencia) && !cruza) {
          salida.add(HuecoLibre(inicio: inicio, fin: fin));
        }
      }
    }
  }
  salida.sort((a, b) => a.inicio.compareTo(b.inicio));
  return salida;
}

int _minutos(String hhmm) {
  final partes = hhmm.split(':');
  final hora = int.tryParse(partes.first) ?? 0;
  final minuto = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
  return hora * 60 + minuto;
}

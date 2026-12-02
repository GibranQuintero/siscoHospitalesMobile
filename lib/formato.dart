import 'dart:convert';
import 'dart:typed_data';

const dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String limpio(String texto) {
  return texto
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('à', 'a')
      .replaceAll('ä', 'a')
      .replaceAll('é', 'e')
      .replaceAll('è', 'e')
      .replaceAll('ë', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ì', 'i')
      .replaceAll('ï', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ò', 'o')
      .replaceAll('ö', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ù', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n');
}

String cadena(dynamic valor) => valor == null ? '' : valor.toString();

bool bandera(dynamic valor) => valor == true || valor == 1 || valor == '1' || valor == 'true';

int? entero(dynamic valor) {
  if (valor == null) return null;
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  return int.tryParse(valor.toString());
}

Map<String, dynamic> mapa(dynamic valor) {
  if (valor is Map<String, dynamic>) return valor;
  if (valor is Map) return Map<String, dynamic>.from(valor);
  return {};
}

List<T> lista<T>(dynamic valor, T Function(Map<String, dynamic>) leer) {
  if (valor is! List) return [];
  return valor.whereType<Map>().map((item) => leer(Map<String, dynamic>.from(item))).toList();
}

DateTime? fechaHora(dynamic valor) {
  final crudo = cadena(valor).trim();
  if (crudo.isEmpty) return null;
  return DateTime.tryParse(crudo)?.toLocal();
}

bool esMismoDia(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

const mesesCortos = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String fechaLarga(DateTime dia) {
  return '${dias[dia.weekday - 1]} ${dia.day} de ${meses[dia.month - 1]}';
}

String fechaTitulo(DateTime dia) {
  final texto = '${dias[dia.weekday - 1]}, ${dia.day} de ${meses[dia.month - 1]}';
  return texto[0].toUpperCase() + texto.substring(1);
}

String fechaCorta(DateTime dia) {
  final mes = mesesCortos[dia.month - 1];
  return '${dia.day} ${mes[0].toUpperCase()}${mes.substring(1)}';
}

int? edadCumplida(String iso, [DateTime? hoy]) {
  final nacimiento = DateTime.tryParse(iso.trim());
  if (nacimiento == null) return null;
  final referencia = hoy ?? DateTime.now();
  var edad = referencia.year - nacimiento.year;
  final aunNoCumple = referencia.month < nacimiento.month || (referencia.month == nacimiento.month && referencia.day < nacimiento.day);
  if (aunNoCumple) edad -= 1;
  return edad < 0 ? null : edad;
}

String fechaDia(String iso) {
  final coincidencia = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso.trim());
  if (coincidencia == null) return iso;
  return '${coincidencia.group(3)}/${coincidencia.group(2)}/${coincidencia.group(1)}';
}

String horaDe(DateTime momento) {
  final hora = momento.hour.toString().padLeft(2, '0');
  final minuto = momento.minute.toString().padLeft(2, '0');
  return '$hora:$minuto';
}

String etiquetaDia(DateTime dia, DateTime hoy) {
  if (esMismoDia(dia, hoy)) return 'Hoy';
  final manana = DateTime(hoy.year, hoy.month, hoy.day).add(const Duration(days: 1));
  if (esMismoDia(dia, manana)) return 'Mañana';
  return fechaLarga(dia);
}

String normalizarBase(String raw) {
  var base = raw.trim();
  if (base.isEmpty) return base;
  if (!base.contains('://')) base = 'http://$base';
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  for (final sufijo in ['/api/consultorio', '/api']) {
    if (base.endsWith(sufijo)) {
      base = base.substring(0, base.length - sufijo.length);
      break;
    }
  }
  return '$base/';
}

const equipoLocal = '172.16.21.170';

/// API de SISCO en producción. Las rutas del consultorio cuelgan de /api/saludomg.
const apiProduccion = 'https://api.centraldeoperaciones.com/';

/// Contrato 651 - UMO220706N63 - 305 (MEDINEEC-PRUEBA).
/// El API lo pide como rfcEmpresa|idCliente|numeroContrato.
const contratoProduccion = 'UMO220706N63|305|651';

bool esDireccionLocal(String host) {
  final limpio = host.toLowerCase();
  if (limpio == 'localhost' || limpio == '127.0.0.1' || limpio == '10.0.2.2' || limpio == '0.0.0.0') return true;
  final partes = limpio.split('.');
  if (partes.length != 4) return false;
  final numeros = partes.map(int.tryParse).toList();
  if (numeros.any((parte) => parte == null)) return false;
  final a = numeros[0]!;
  final b = numeros[1]!;
  if (a == 10 || a == 127) return true;
  if (a == 192 && b == 168) return true;
  if (a == 172 && b >= 16 && b <= 31) return true;
  return false;
}

/// En el simulador de iOS, localhost es la Mac donde corre SISCOAPI: no se reescribe.
/// En Android (emulador o teléfono) localhost no llega a la computadora y se cambia por [equipoLocal].
String hostEnEsteEquipo(String base, {bool esIos = false}) {
  final normal = normalizarBase(base);
  final uri = Uri.tryParse(normal);
  if (uri == null) return normal;
  final locales = esIos ? const {'10.0.2.2'} : const {'localhost', '127.0.0.1', '10.0.2.2'};
  if (locales.contains(uri.host)) {
    return uri.replace(host: equipoLocal).toString();
  }
  return normal;
}

String etiquetaSurtido(String estado) {
  switch (estado) {
    case 'surtido':
    case 'entregado':
      return 'Surtido';
    case 'no_surtido':
      return 'No surtido';
    default:
      return 'Pendiente';
  }
}

String etiquetaOrden(String estado) {
  switch (estado) {
    case 'recibida':
      return 'Aprobada';
    case 'en_proceso':
      return 'En proceso';
    case 'resultado':
      return 'Con evidencia';
    case 'cancelada':
      return 'Cancelada';
    default:
      return 'Pendiente';
  }
}

String etiquetaEstado(String estado) {
  const mapa = {
    'no_confirmada': 'No confirmada',
    'confirmada': 'Confirmada',
    'en_consulta': 'En consulta',
    'terminada': 'Terminada',
    'cancelada': 'Cancelada',
    'inasistencia': 'Inasistencia',
  };
  return mapa[estado] ?? estado.replaceAll('_', ' ');
}

/// La ficha guarda la foto como data URL o como base64. Una URL http se deja para otro visor.
Uint8List? bytesDeFoto(String foto) {
  final texto = foto.trim();
  if (texto.isEmpty || texto.startsWith('http://') || texto.startsWith('https://')) return null;
  final coma = texto.indexOf(',');
  final carga = texto.startsWith('data:') && coma >= 0 ? texto.substring(coma + 1) : texto;
  try {
    return base64Decode(carga);
  } catch (_) {
    return null;
  }
}

String etiquetaTraslado(String estado) {
  const mapa = {
    'solicitado': 'Solicitado',
    'asignado': 'Ambulancia asignada',
    'en_camino': 'En camino',
    'entregado': 'Llegó al destino',
    'cerrado': 'Cerrado',
    'cancelado': 'Cancelado',
    'no_realizado': 'No realizado',
  };
  return mapa[estado] ?? estado.replaceAll('_', ' ');
}

const pasosRecorrido = ['Agenda', 'Llegada', 'Consulta', 'Término'];

/// Paso visible de la cita. Negativo cuando la cita ya no recorre (cancelada o inasistencia).
int pasoRecorrido(String estado) {
  switch (estado) {
    case 'terminada':
      return 3;
    case 'en_consulta':
      return 2;
    case 'confirmada':
      return 1;
    case 'no_confirmada':
      return 0;
    default:
      return -1;
  }
}

String etiquetaReferencia(String estado) {
  const mapa = {
    'solicitada': 'Solicitada',
    'recibida': 'Recibida',
    'atendida': 'Atendida',
    'contrarreferida': 'Con respuesta',
    'cerrada': 'Cerrada',
    'rechazada': 'Rechazada',
    'cancelada': 'Cancelada',
  };
  return mapa[estado] ?? estado.replaceAll('_', ' ');
}

String etiquetaCirugia(String estado) {
  const mapa = {
    'programada': 'Programada',
    'realizada': 'Realizada',
    'cerrada': 'Cerrada',
    'cancelada': 'Cancelada',
  };
  return mapa[estado] ?? estado.replaceAll('_', ' ');
}

String etiquetaNivel(String nivel) {
  const mapa = {
    'primer': 'Primer nivel',
    'segundo': 'Segundo nivel',
    'tercer': 'Tercer nivel',
  };
  return mapa[nivel] ?? '';
}

String etiquetaTipoHospital(String tipo) {
  const mapa = {
    'aseguradora': 'Aseguradora',
    'matriz': 'Matriz',
    'sucursal': 'Sucursal',
  };
  return mapa[tipo] ?? tipo;
}

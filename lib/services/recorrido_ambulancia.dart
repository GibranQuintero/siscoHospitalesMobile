import 'dart:convert';

import 'package:http/http.dart' as http;

class PuntoMapa {
  const PuntoMapa({required this.latitud, required this.longitud, required this.titulo, required this.detalle});

  final double latitud;
  final double longitud;
  final String titulo;
  final String detalle;
}

class TramoMapa {
  const TramoMapa({required this.salida, required this.llegada, required this.vaPorElPaciente});

  final PuntoMapa salida;
  final PuntoMapa llegada;

  /// La unidad todavía va hacia el domicilio. Si no, ya lleva al paciente al hospital.
  final bool vaPorElPaciente;
}

class RutaCalle {
  const RutaCalle({required this.puntos, required this.metros, required this.segundos});

  final List<({double lat, double lng})> puntos;
  final int metros;
  final int segundos;
}

bool vaPorElPaciente(String estatus) => estatus != 'entregado' && estatus != 'cerrado';

/// Une la ambulancia con el paciente, o al paciente con el hospital destino.
TramoMapa? armarTramo({
  required String estatus,
  required PuntoMapa? paciente,
  required PuntoMapa? unidad,
  required PuntoMapa? hospitalDestino,
}) {
  if (paciente == null) return null;
  if (vaPorElPaciente(estatus)) {
    if (unidad == null) return null;
    return TramoMapa(salida: unidad, llegada: paciente, vaPorElPaciente: true);
  }
  final meta = hospitalDestino ?? unidad;
  if (meta == null) return null;
  return TramoMapa(salida: paciente, llegada: meta, vaPorElPaciente: false);
}

RutaCalle? leerRutaOsrm(String cuerpo) {
  final data = jsonDecode(cuerpo);
  if (data is! Map || data['code'] != 'Ok') return null;
  final routes = data['routes'];
  if (routes is! List || routes.isEmpty || routes.first is! Map) return null;
  final ruta = routes.first as Map;
  final geometry = ruta['geometry'];
  if (geometry is! Map) return null;
  final coords = geometry['coordinates'];
  if (coords is! List) return null;
  final puntos = <({double lat, double lng})>[];
  for (final par in coords) {
    if (par is! List || par.length < 2 || par[0] is! num || par[1] is! num) continue;
    puntos.add((lat: (par[1] as num).toDouble(), lng: (par[0] as num).toDouble()));
  }
  if (puntos.length < 2) return null;
  return RutaCalle(
    puntos: puntos,
    metros: (ruta['distance'] as num?)?.round() ?? 0,
    segundos: (ruta['duration'] as num?)?.round() ?? 0,
  );
}

String textoDistancia(int metros) {
  if (metros < 1000) return '$metros m';
  final km = metros / 1000;
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
}

String textoTiempo(int segundos) {
  final minutos = (segundos / 60).ceil().clamp(1, 9999);
  if (minutos < 60) return '$minutos min';
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  return resto == 0 ? '$horas h' : '$horas h $resto min';
}

Future<({double lat, double lng})?> ubicarDireccion(String consulta) async {
  final texto = consulta.trim();
  if (texto.isEmpty) return null;
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'format': 'jsonv2',
    'limit': '1',
    'q': texto,
  });
  final respuesta = await http.get(uri, headers: const {
    'User-Agent': 'SISCO-Hospitales-Mobile/1.1',
    'Accept': 'application/json',
  }).timeout(const Duration(seconds: 8));
  if (respuesta.statusCode != 200) return null;
  final lista = jsonDecode(respuesta.body);
  if (lista is! List || lista.isEmpty || lista.first is! Map) return null;
  final lat = double.tryParse('${lista.first['lat']}');
  final lng = double.tryParse('${lista.first['lon']}');
  if (lat == null || lng == null) return null;
  return (lat: lat, lng: lng);
}

Future<RutaCalle?> pedirRuta(double lat1, double lng1, double lat2, double lng2) async {
  final uri = Uri.parse(
    'https://router.project-osrm.org/route/v1/driving/$lng1,$lat1;$lng2,$lat2?overview=full&geometries=geojson',
  );
  final respuesta = await http.get(uri, headers: const {
    'User-Agent': 'SISCO-Hospitales-Mobile/1.1',
  }).timeout(const Duration(seconds: 8));
  if (respuesta.statusCode != 200) return null;
  return leerRutaOsrm(respuesta.body);
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../formato.dart';

class ConsultorioException implements Exception {
  ConsultorioException(this.mensaje);
  final String mensaje;

  @override
  String toString() => mensaje;
}

class ApiConfig {
  static const clave = 'sisco_api_base';

  /// Producción: https://api.centraldeoperaciones.com/api/
  static String porPlataforma() => apiProduccion;

  static Future<String> leer() async {
    final prefs = await SharedPreferences.getInstance();
    final guardada = prefs.getString(clave);
    if (guardada == null || guardada.trim().isEmpty) return porPlataforma();
    final normal = hostEnEsteEquipo(guardada, esIos: Platform.isIOS);
    final uri = Uri.tryParse(normal);
    if (uri == null || esDireccionLocal(uri.host)) return porPlataforma();
    return normal;
  }

  static Future<void> guardar(String base) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(clave, hostEnEsteEquipo(base, esIos: Platform.isIOS));
  }

  static Future<void> olvidar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(clave);
  }
}

String _mensajeHttp(int status, String body, String ruta) {
  try {
    final cuerpo = jsonDecode(body);
    if (cuerpo is Map) {
      final mensaje = cadena(cuerpo['message']);
      if (mensaje.contains('192.168.200.110')) {
        return 'SISCOAPI no alcanza la base del consultorio en 192.168.200.110.';
      }
      if (mensaje.isNotEmpty) return mensaje;
      final error = cadena(cuerpo['error']);
      if (error.isNotEmpty) return error;
    }
  } catch (_) {}
  if (status == 401) return 'SISCOAPI rechazó la sesión.';
  return 'El API respondió $status en $ruta.';
}

class ConsultorioApi {
  ConsultorioApi(this.origen, {this.cabeceras = const {'Accept': 'application/json'}});

  final String origen;
  final Map<String, String> cabeceras;

  Map<String, String> get _cabeceras => {...cabeceras, 'x-contrato': contratoProduccion};

  Future<String> crearMeet({String? folio, String? inicio, String? fin, String? resumen}) async {
    final uri = Uri.parse('${origen}api/llamada/consultorio');
    try {
      final respuesta = await http
          .post(
            uri,
            headers: {..._cabeceras, 'Content-Type': 'application/json'},
            body: jsonEncode({'folio': folio, 'inicio': inicio, 'fin': fin, 'resumen': resumen}),
          )
          .timeout(const Duration(seconds: 25));
      final cuerpo = jsonDecode(respuesta.body);
      final mapaCuerpo = cuerpo is Map ? Map<String, dynamic>.from(cuerpo) : <String, dynamic>{};
      if (respuesta.statusCode >= 400) {
        throw ConsultorioException(cadena(mapaCuerpo['message']).isNotEmpty ? cadena(mapaCuerpo['message']) : 'No se pudo crear la sala de Meet.');
      }
      final enlace = cadena(mapaCuerpo['meetingUri']);
      if (enlace.isEmpty) {
        throw ConsultorioException('La sala no devolvió un enlace de Meet.');
      }
      return enlace;
    } on ConsultorioException {
      rethrow;
    } on TimeoutException {
      throw ConsultorioException('Meet tardó demasiado en responder.');
    } on SocketException {
      throw ConsultorioException('No hay conexión con SISCOAPI para crear la sala.');
    }
  }

  Future<void> abrirEnEscritorio(String enlace) async {
    final uri = Uri.parse('${origen}api/llamada/consultorio/escritorio');
    try {
      final respuesta = await http
          .post(
            uri,
            headers: {..._cabeceras, 'Content-Type': 'application/json'},
            body: jsonEncode({'meetingUri': enlace}),
          )
          .timeout(const Duration(seconds: 15));
      if (respuesta.statusCode >= 400) {
        throw ConsultorioException(_mensajeHttp(respuesta.statusCode, respuesta.body, 'escritorio'));
      }
    } on ConsultorioException {
      rethrow;
    } on TimeoutException {
      throw ConsultorioException('La sesión de escritorio tardó demasiado.');
    } on SocketException {
      throw ConsultorioException('No hay conexión con SISCOAPI para abrir el escritorio.');
    }
  }

  Future<Map<String, dynamic>> post(String ruta, Map<String, dynamic> cuerpo) async {
    final uri = Uri.parse('${origen}api/saludomg$ruta');
    try {
      final respuesta = await http
          .post(uri, headers: {..._cabeceras, 'Content-Type': 'application/json'}, body: jsonEncode(cuerpo))
          .timeout(const Duration(seconds: 40));
      if (respuesta.statusCode >= 400) {
        throw ConsultorioException(_mensajeHttp(respuesta.statusCode, respuesta.body, ruta));
      }
      if (respuesta.body.trim().isEmpty) return {};
      final decodificado = jsonDecode(respuesta.body);
      if (decodificado is Map<String, dynamic>) return decodificado;
      if (decodificado is Map) return Map<String, dynamic>.from(decodificado);
      return {};
    } on ConsultorioException {
      rethrow;
    } on TimeoutException {
      throw ConsultorioException('El API tardó demasiado en guardar.');
    } on SocketException {
      throw ConsultorioException('No hay conexión con el API para guardar.');
    }
  }

  Future<void> put(String ruta, Map<String, dynamic> cuerpo) async {
    final uri = Uri.parse('${origen}api/saludomg$ruta');
    try {
      final respuesta = await http
          .put(uri, headers: {..._cabeceras, 'Content-Type': 'application/json'}, body: jsonEncode(cuerpo))
          .timeout(const Duration(seconds: 40));
      if (respuesta.statusCode >= 400) {
        throw ConsultorioException(_mensajeHttp(respuesta.statusCode, respuesta.body, ruta));
      }
    } on ConsultorioException {
      rethrow;
    } on TimeoutException {
      throw ConsultorioException('El API tardó demasiado en guardar.');
    } on SocketException {
      throw ConsultorioException('No hay conexión con el API para guardar.');
    }
  }

  Future<Map<String, dynamic>> get(String ruta) async {
    final uri = Uri.parse('${origen}api/saludomg$ruta');
    try {
      final respuesta = await http.get(uri, headers: _cabeceras).timeout(const Duration(seconds: 40));
      if (respuesta.statusCode >= 400) {
        throw ConsultorioException(_mensajeHttp(respuesta.statusCode, respuesta.body, ruta));
      }
      final cuerpo = jsonDecode(respuesta.body);
      if (cuerpo is Map<String, dynamic>) return cuerpo;
      if (cuerpo is Map) return Map<String, dynamic>.from(cuerpo);
      throw ConsultorioException('La respuesta de $ruta no tiene el formato del consultorio.');
    } on ConsultorioException {
      rethrow;
    } on TimeoutException {
      throw ConsultorioException('El API tardó demasiado en responder.');
    } on SocketException {
      throw ConsultorioException(
        'No hay conexión con el API. Revisa que SISCOAPI esté encendido y que la dirección en Ajustes sea alcanzable desde este dispositivo.',
      );
    }
  }

  Future<void> leerTodo({
    required void Function(Map<String, dynamic> contrato) contrato,
    required void Function(Map<String, dynamic> agenda) agenda,
    required void Function(Map<String, dynamic> paciente) paciente,
    required void Function(Map<String, dynamic> hospital) hospital,
    required void Function(Map<String, dynamic> medico) medico,
  }) async {
    final partes = await Future.wait([
      get('/contrato'),
      get('/agenda'),
      get('/paciente'),
      get('/hospital'),
      get('/medico'),
    ]);
    contrato(partes[0]);
    agenda(partes[1]);
    paciente(partes[2]);
    hospital(partes[3]);
    medico(partes[4]);
  }
}

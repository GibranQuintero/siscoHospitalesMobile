import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../datos_prueba.dart';
import '../formato.dart';
import '../models/agenda_libre.dart';
import '../models/consultorio.dart';
import '../models/hoja_ingreso.dart';
import '../services/consultorio_api.dart';
import '../services/lectura_qr.dart';
import '../services/notificaciones.dart';
import '../services/roles.dart';
import '../services/sesion.dart';

enum ModuloApp { paciente, doctor, recepcion, admin, farmacia, laboratorio, ambulancias, cirugia, callcenter }

ModuloApp? moduloDe(String valor) {
  switch (valor) {
    case 'paciente':
      return ModuloApp.paciente;
    case 'doctor':
      return ModuloApp.doctor;
    case 'recepcion':
      return ModuloApp.recepcion;
    case 'admin':
      return ModuloApp.admin;
    case 'farmacia':
      return ModuloApp.farmacia;
    case 'laboratorio':
      return ModuloApp.laboratorio;
    case 'ambulancias':
      return ModuloApp.ambulancias;
    case 'cirugia':
      return ModuloApp.cirugia;
    case 'callcenter':
      return ModuloApp.callcenter;
  }
  return null;
}

String claveModulo(ModuloApp modulo) {
  switch (modulo) {
    case ModuloApp.paciente:
      return 'paciente';
    case ModuloApp.doctor:
      return 'doctor';
    case ModuloApp.recepcion:
      return 'recepcion';
    case ModuloApp.admin:
      return 'admin';
    case ModuloApp.farmacia:
      return 'farmacia';
    case ModuloApp.laboratorio:
      return 'laboratorio';
    case ModuloApp.ambulancias:
      return 'ambulancias';
    case ModuloApp.cirugia:
      return 'cirugia';
    case ModuloApp.callcenter:
      return 'callcenter';
  }
}

String tituloModulo(ModuloApp modulo) {
  switch (modulo) {
    case ModuloApp.paciente:
      return 'Derechohabientes';
    case ModuloApp.doctor:
      return 'Doctores';
    case ModuloApp.recepcion:
      return 'Recepción';
    case ModuloApp.admin:
      return 'Administración';
    case ModuloApp.farmacia:
      return 'Farmacia';
    case ModuloApp.laboratorio:
      return 'Laboratorio';
    case ModuloApp.ambulancias:
      return 'Ambulancias';
    case ModuloApp.cirugia:
      return 'Cirugías';
    case ModuloApp.callcenter:
      return 'Call center';
  }
}

String? siguienteEstadoRecepcion(String estado) {
  switch (estado) {
    case 'no_confirmada':
      return 'confirmada';
    case 'confirmada':
      return 'en_consulta';
  }
  return null;
}

String? accionRecepcion(String estado) {
  switch (estado) {
    case 'no_confirmada':
      return 'Confirmar cita';
    case 'confirmada':
      return 'Registrar llegada';
  }
  return null;
}

class ConsultorioScope extends InheritedNotifier<ConsultorioStore> {
  const ConsultorioScope({super.key, required ConsultorioStore store, required super.child}) : super(notifier: store);

  static ConsultorioStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ConsultorioScope>();
    assert(scope != null, 'ConsultorioScope no está en el árbol');
    return scope!.notifier!;
  }
}

class ConsultorioStore extends ChangeNotifier {
  ConsultorioStore({this.cargando = false});

  var _activo = true;
  bool cargando;
  bool demostracion = false;
  bool listo = false;
  Sesion? sesion;
  ModuloApp? modulo;
  String pacienteActivoId = '';
  String telefonoCat = '';
  String cuentaTelefono = '';
  List<AvisoCita> citasNuevas = [];
  List<EquivalenciaRol> equivalencias = [];
  final salas = <String, String>{};
  String? error;
  String origen = '';
  String cuenta = '';
  String clinica = '';
  List<Paciente> pacientes = [];
  List<Cita> citas = [];
  List<HospitalRed> hospitales = [];
  List<Medico> medicos = [];
  List<Mensaje> mensajes = [];
  List<ConsultaClinica> consultas = [];
  FocoQr? focoQr;
  List<ExpedienteClinico> expedientes = [];
  List<TrasladoCampo> traslados = [];
  List<CirugiaCampo> cirugias = [];
  List<ReferenciaCampo> referencias = [];
  List<AgendaMedico> agendas = [];
  List<BloqueoAgenda> bloqueos = [];
  List<CuponBeneficio> cupones = [];
  bool beneficiosActivo = false;
  Map<String, String> catalogoEspecialidad = {};
  String cuentaCedula = '';
  String cuentaInstitucion = '';
  String cuentaEstablecimiento = '';
  String cuentaDomicilio = '';
  Map<String, dynamic> _paqueteAgenda = {};
  Map<String, dynamic> _paquetePaciente = {};
  Map<String, dynamic> _paqueteConsulta = {};
  Map<String, dynamic> _paqueteTraslado = {};
  Map<String, dynamic> _paqueteCirugia = {};
  Map<String, dynamic> _paqueteReferencia = {};
  final List<Map<String, dynamic>> _historialSuelto = [];
  Future<void>? _guardadoConsulta;
  var _versionConsulta = 0;

  String get titulo {
    if (cuenta.isNotEmpty) return cuenta;
    if (clinica.isNotEmpty) return clinica;
    return 'SISCO Servicios Médicos';
  }

  String get subtitulo => cuenta.isNotEmpty && clinica.isNotEmpty ? clinica : '';

  String get telefonoParaCat => telefonoCat.isNotEmpty ? telefonoCat : cuentaTelefono;

  String enlaceMeet(Cita cita) {
    final creada = salas[cita.id];
    if (creada != null && creada.isNotEmpty) return creada;
    return cita.videollamadaUrl;
  }

  static const _claveModulo = 'sisco_modulo';
  static const _clavePaciente = 'sisco_paciente_activo';

  Paciente? get pacienteActivo {
    if (pacienteActivoId.isNotEmpty) {
      final elegido = porId(pacienteActivoId);
      if (elegido != null) return elegido;
    }
    final correo = (sesion?.email ?? '').trim().toLowerCase();
    if (correo.isEmpty) return null;
    for (final paciente in pacientes) {
      if (paciente.correo.trim().toLowerCase() == correo) return paciente;
    }
    return null;
  }

  bool _ligado(String valor) {
    final texto = valor.trim().toLowerCase();
    if (texto.isEmpty) return false;
    final correo = (sesion?.email ?? '').trim().toLowerCase();
    final usuario = (sesion?.userName ?? '').trim().toLowerCase();
    return texto == correo || texto == usuario;
  }

  /// Médico cuyo correo o usuario de SISCO es el de la sesión. Con eso se avisa solo su agenda.
  Medico? get medicoDeSesion {
    for (final medico in medicos) {
      if (_ligado(medico.correo) || _ligado(medico.usuarioSisco)) return medico;
    }
    return null;
  }

  /// Derechohabiente de la sesión, por correo o por usuario de SISCO. No usa el expediente que alguien eligió a mano.
  Paciente? get pacienteDeSesion {
    for (final paciente in pacientes) {
      if (_ligado(paciente.correo) || _ligado(paciente.usuarioSisco)) return paciente;
    }
    return null;
  }

  bool get esAdministrador => demostracion || clavesDeRoles(sesion?.roles ?? const [], equivalencias).contains('administrador');

  /// Módulos que este usuario puede abrir. En la demostración, todos.
  List<ModuloApp> get modulosPermitidos {
    if (demostracion) {
      return [for (final clave in ordenModulos) moduloDe(clave)!];
    }
    final claves = clavesDeRoles(sesion?.roles ?? const [], equivalencias);
    final permitidos = [
      for (final clave in modulosDe(claves, pacienteLigado: pacienteDeSesion != null, medicoLigado: medicoDeSesion != null))
        if (moduloDe(clave) != null) moduloDe(clave)!,
    ];
    if (permitidos.isEmpty) {
      return [for (final clave in ordenModulos) moduloDe(clave)!];
    }
    if (!permitidos.contains(ModuloApp.paciente)) {
      permitidos.insert(0, ModuloApp.paciente);
    }
    return permitidos;
  }

  /// En el módulo del médico, solo sus citas. Recepción, farmacia y administración siguen viendo el contrato.
  bool citaVisible(Cita cita) {
    if (demostracion || esAdministrador || modulo != ModuloApp.doctor) return true;
    final medico = medicoDeSesion;
    if (medico == null) return false;
    return cita.medicoId == medico.id;
  }

  Future<void> restaurar() async {
    sesion = await Sesion.leer();
    telefonoCat = await Sesion.leerTelefonoCat();
    final prefs = await SharedPreferences.getInstance();
    modulo = moduloDe(prefs.getString(_claveModulo) ?? '');
    pacienteActivoId = prefs.getString(_clavePaciente) ?? '';
    listo = true;
    _avisar();
  }

  Future<void> elegirModulo(ModuloApp valor) async {
    modulo = valor;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveModulo, claveModulo(valor));
    _avisar();
  }

  Future<void> quitarModulo() async {
    modulo = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveModulo);
    _avisar();
  }

  Future<void> elegirPaciente(String id) async {
    pacienteActivoId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clavePaciente, id);
    _avisar();
  }

  void entrarSinRed() {
    demostracion = true;
    sesion = const Sesion(token: 'local', idUsuario: '', nombre: '', email: '');
    modulo = null;
    pacienteActivoId = '';
    listo = true;
    _llenarPrueba();
    _avisar();
  }

  void usarDemostracion() {
    demostracion = true;
    listo = true;
    _llenarPrueba();
    _avisar();
  }

  void _llenarPrueba({bool conservarOperacion = false}) {
    _paqueteAgenda = {};
    _paquetePaciente = {};
    _paqueteConsulta = {};
    _paqueteTraslado = {};
    _paqueteCirugia = {};
    _paqueteReferencia = {};
    _historialSuelto.clear();
    cuenta = 'SISCO Servicios Médicos';
    cuentaCedula = '';
    cuentaInstitucion = '';
    cuentaEstablecimiento = '';
    cuentaDomicilio = '';
    clinica = 'Consultorio Roma';
    cuentaTelefono = '5550000000';
    telefonoCat = '5550000000';
    origen = '';
    error = null;
    pacientes = DatosPrueba.pacientes();
    citas = DatosPrueba.citas();
    hospitales = DatosPrueba.hospitales();
    medicos = DatosPrueba.medicos();
    catalogoEspecialidad = DatosPrueba.especialidades();
    agendas = DatosPrueba.agendas();
    bloqueos = [];
    cupones = DatosPrueba.cupones();
    beneficiosActivo = true;
    if (!conservarOperacion) {
      mensajes = DatosPrueba.mensajes();
      consultas = DatosPrueba.consultas();
      expedientes = DatosPrueba.expedientes();
      traslados = DatosPrueba.traslados();
      cirugias = DatosPrueba.cirugias();
      referencias = DatosPrueba.referencias();
    }
  }

  Future<void> entrar(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ConsultorioException('Escribe el correo y la contraseña.');
    }
    sesion = await Sesion.entrar(email, password);
    telefonoCat = await Sesion.leerTelefonoCat();
    final prefs = await SharedPreferences.getInstance();
    modulo = moduloDe(prefs.getString(_claveModulo) ?? '');
    pacienteActivoId = prefs.getString(_clavePaciente) ?? '';
    listo = true;
    _avisar();
    await cargar();
  }

  Future<void> salir() async {
    if (demostracion) {
      sesion = null;
      modulo = null;
      pacienteActivoId = '';
      focoQr = null;
      _llenarPrueba();
      _avisar();
      return;
    }
    await Sesion.olvidar();
    sesion = null;
    modulo = null;
    pacienteActivoId = '';
    focoQr = null;
    salas.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveModulo);
    await prefs.remove(_clavePaciente);
    pacientes = [];
    citas = [];
    hospitales = [];
    medicos = [];
    mensajes = [];
    citasNuevas = [];
    equivalencias = [];
    consultas = [];
    expedientes = [];
    agendas = [];
    bloqueos = [];
    cupones = [];
    beneficiosActivo = false;
    error = null;
    _avisar();
  }

  Future<void> guardarTelefonoCat(String telefono) async {
    telefonoCat = telefono.trim();
    await Sesion.guardarTelefonoCat(telefonoCat);
    _avisar();
  }

  Future<String> salaMeet(Cita cita) async {
    if (demostracion) {
      final local = enlaceMeet(cita);
      if (local.isNotEmpty) return local;
      throw ConsultorioException('En el recorrido de prueba la videollamada no se conecta.');
    }
    final existente = enlaceMeet(cita);
    if (existente.isNotEmpty) return existente;
    origen = origen.isEmpty ? await ApiConfig.leer() : origen;
    final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
    final paciente = nombrePaciente(cita.pacienteId);
    final enlace = await api.crearMeet(
      folio: cita.folio.isNotEmpty ? cita.folio : cita.id,
      inicio: cita.inicio?.toIso8601String(),
      fin: cita.fin?.toIso8601String(),
      resumen: cita.motivo.isEmpty ? 'Consulta $paciente' : 'Consulta $paciente · ${cita.motivo}',
    );
    salas[cita.id] = enlace;
    _avisar();
    return enlace;
  }

  Future<void> abrirEnEscritorio(String enlace) async {
    if (demostracion) {
      throw ConsultorioException('En el recorrido de prueba la sesión de escritorio no se abre.');
    }
    origen = origen.isEmpty ? await ApiConfig.leer() : origen;
    final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
    await api.abrirEnEscritorio(enlace);
  }

  Future<void> cargar() async {
    if (demostracion) {
      cargando = true;
      _avisar();
      _llenarPrueba(conservarOperacion: true);
      cargando = false;
      _avisar();
      return;
    }
    cargando = true;
    error = null;
    _avisar();
    try {
      origen = await ApiConfig.leer();
      telefonoCat = await Sesion.leerTelefonoCat();
      final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
      await api.leerTodo(
        contrato: (json) {
          final datosCuenta = mapa(json['cuenta']);
          cuenta = cadena(datosCuenta['nombre']);
          cuentaTelefono = cadena(datosCuenta['telefono']);
          cuentaCedula = cadena(datosCuenta['cedula']);
          cuentaInstitucion = cadena(datosCuenta['institucion']);
          cuentaEstablecimiento = cadena(datosCuenta['establecimiento']);
          cuentaDomicilio = cadena(datosCuenta['domicilio']);
          final crudos = json['rolesSisco'];
          equivalencias = [
            for (final item in crudos is List ? crudos : const [])
              if (item is Map) EquivalenciaRol.fromJson(Map<String, dynamic>.from(item)),
          ];
          beneficiosActivo = bandera(json['beneficiosActivo']);
          cupones = lista(json['cupones'], CuponBeneficio.fromJson);
        },
        agenda: (json) {
          _paqueteAgenda = Map<String, dynamic>.from(json);
          clinica = cadena(json['clinica']);
          citas = lista(json['citas'], Cita.fromJson);
          agendas = lista(json['agendasMedico'], AgendaMedico.fromJson);
          bloqueos = lista(json['bloqueos'], BloqueoAgenda.fromJson);
        },
        paciente: (json) {
          _paquetePaciente = Map<String, dynamic>.from(json);
          pacientes = lista(json['pacientes'], Paciente.fromJson);
          mensajes = lista(json['mensajes'], Mensaje.fromJson);
        },
        hospital: (json) {
          hospitales = lista(json['hospitales'], HospitalRed.fromJson)..sort((a, b) => a.nombre.compareTo(b.nombre));
          catalogoEspecialidad = {
            for (final item in lista(json['catalogoEspecialidad'], (e) => e))
              if (cadena(item['clave']).isNotEmpty) cadena(item['clave']): cadena(item['nombre']),
          };
        },
        medico: (json) {
          medicos = lista(json['medicos'], Medico.fromJson)..sort((a, b) => a.nombreCompleto.compareTo(b.nombreCompleto));
        },
      );
      expedientes = [];
      await _leerOpcional('/consulta', (json) {
        _paqueteConsulta = json;
        consultas = lista(json['consultas'], ConsultaClinica.fromJson);
      });
      await _leerOpcional('/traslado', (json) {
        _paqueteTraslado = json;
        traslados = lista(json['traslados'], TrasladoCampo.fromJson);
      });
      await _leerOpcional('/cirugia', (json) {
        _paqueteCirugia = json;
        cirugias = lista(json['cirugias'], CirugiaCampo.fromJson);
      });
      await _leerOpcional('/referencia', (json) {
        _paqueteReferencia = json;
        referencias = lista(json['referencias'], ReferenciaCampo.fromJson);
      });
      await _revisarAvisos();
      await _cuadrarModulo();
    } on ConsultorioException catch (e) {
      error = e.mensaje;
    } catch (_) {
      error = 'No se pudo leer el consultorio.';
    } finally {
      cargando = false;
      _avisar();
    }
  }

  void _avisar() {
    if (_activo) notifyListeners();
  }

  @override
  void dispose() {
    _activo = false;
    super.dispose();
  }

  Future<void> guardarOrigen(String base) async {
    await ApiConfig.guardar(base);
    await cargar();
  }

  Future<void> restaurarOrigen() async {
    await ApiConfig.olvidar();
    await cargar();
  }

  void enfocarQr({String pacienteId = '', String consultaId = '', String ordenId = ''}) {
    focoQr = FocoQr(sello: (focoQr?.sello ?? 0) + 1, pacienteId: pacienteId, consultaId: consultaId, ordenId: ordenId);
    _avisar();
  }

  Paciente? porId(String id) {
    for (final paciente in pacientes) {
      if (paciente.id == id) return paciente;
    }
    return null;
  }

  String nombrePaciente(String id) => porId(id)?.nombreCompleto ?? 'Derechohabiente';

  String nombreMedico(String id) {
    for (final medico in medicos) {
      if (medico.id == id) return medico.nombreCompleto;
    }
    return 'Médico sin registrar';
  }

  /// Misma línea de la agenda web: afiliación · folio de consulta · región.
  String lineaAgenda(Cita cita) {
    final paciente = porId(cita.pacienteId);
    final afiliacion = (paciente?.afiliacion ?? '').isEmpty ? 'Sin afiliación' : paciente!.afiliacion;
    final region = paciente?.regionAgenda ?? 'Sin región';
    return '$afiliacion · ${folioConsulta(cita)} · $region';
  }

  String folioConsulta(Cita cita) {
    for (final consulta in consultas) {
      if (consulta.citaId == cita.id && consulta.folio.trim().isNotEmpty) return consulta.folio;
    }
    if (cita.folio.trim().isNotEmpty) return cita.folio;
    return 'Sin folio';
  }

  List<Cita> get llamadasPendientes {
    return citas.where((cita) => cita.sinHospital && cita.estado != 'cancelada').toList();
  }

  List<String> get sedesAgenda {
    final nombres = <String>{};
    for (final hospital in hospitales) {
      if (hospital.nombre.trim().isNotEmpty) nombres.add(hospital.nombre.trim());
    }
    for (final cita in citas) {
      if (cita.clinica.trim().isNotEmpty) nombres.add(cita.clinica.trim());
    }
    final lista = nombres.toList()..sort();
    return lista;
  }

  ExpedienteClinico? expedienteDe(String pacienteId) {
    for (final expediente in expedientes) {
      if (expediente.pacienteId == pacienteId) return expediente;
    }
    return null;
  }

  List<ConsultaClinica> consultasDe(String pacienteId) {
    return consultas.where((consulta) => consulta.pacienteId == pacienteId).toList();
  }

  Future<bool> dejarMensaje(String pacienteId, String texto) async {
    final limpio = texto.trim();
    if (pacienteId.isEmpty || limpio.isEmpty) return false;
    final aviso = Mensaje(
      id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
      pacienteId: pacienteId,
      texto: limpio,
      de: 'paciente',
      cuando: DateTime.now(),
    );
    mensajes = [aviso, ...mensajes];
    _avisar();
    if (demostracion) return true;
    if (_paquetePaciente.isEmpty) {
      mensajes = mensajes.where((mensaje) => mensaje.id != aviso.id).toList();
      error = 'No hay ficha del servidor para guardar el aviso.';
      _avisar();
      return false;
    }
    final anterior = _clon(_paquetePaciente);
    final crudos = _paquetePaciente['mensajes'];
    final fila = {'id': aviso.id, 'pacienteId': pacienteId, 'texto': limpio, 'de': 'paciente', 'cuando': aviso.cuando?.toIso8601String()};
    if (crudos is List) {
      crudos.insert(0, fila);
    } else {
      _paquetePaciente['mensajes'] = [fila];
    }
    final ok = await _enviar('/paciente', _paquetePaciente);
    if (!ok) {
      _paquetePaciente = anterior;
      mensajes = mensajes.where((mensaje) => mensaje.id != aviso.id).toList();
      _avisar();
    }
    return ok;
  }

  /// La urgencia queda en la misma nota que ve el CAT en la web.
  Future<bool> reportarUrgencia(String pacienteId, String texto, {String citaId = ''}) async {
    final limpio = texto.trim();
    if (pacienteId.isEmpty || limpio.isEmpty) return false;
    if (citaId.isNotEmpty) _anotarHistorial(citaId, 'Posible urgencia, no se agendó. $limpio');
    if (demostracion) return true;
    if (_paquetePaciente.isEmpty) {
      error = 'No hay ficha del servidor para avisar la urgencia.';
      _avisar();
      return false;
    }
    final anterior = _clon(_paquetePaciente);
    final fila = {
      'id': 'n-urg-${DateTime.now().millisecondsSinceEpoch}',
      'pacienteId': pacienteId,
      'titulo': 'Urgencia detectada en la llamada',
      'texto': limpio,
      'cuando': DateTime.now().toIso8601String(),
    };
    final crudos = _paquetePaciente['notasMedico'];
    if (crudos is List) {
      crudos.insert(0, fila);
    } else {
      _paquetePaciente['notasMedico'] = [fila];
    }
    final ok = await _enviar('/paciente', _paquetePaciente);
    if (!ok) {
      _paquetePaciente = anterior;
      _avisar();
      return false;
    }
    if (citaId.isNotEmpty && _paqueteAgenda.isNotEmpty) {
      final okAgenda = await _enviar('/agenda', _clon(_paqueteAgenda));
      if (!okAgenda) _avisar();
    }
    return ok;
  }

  void cerrarAvisos() {
    if (citasNuevas.isEmpty) return;
    citasNuevas = [];
    _avisar();
  }

  /// La primera lectura solo anota las citas que ya existían. Las que aparezcan después avisan al paciente y al médico.
  Future<void> _revisarAvisos() async {
    final prefs = await SharedPreferences.getInstance();
    const claveVistas = 'sisco_citas_vistas';
    final primera = !prefs.containsKey(claveVistas);
    final vistas = (prefs.getStringList(claveVistas) ?? []).toSet();
    final medico = medicoDeSesion;
    final paciente = pacienteDeSesion;
    final frescos = <AvisoCita>[];
    final hoy = DateTime.now();
    for (final cita in citas) {
      if (cita.id.isEmpty || cita.inicio == null || cita.estado == 'cancelada') continue;
      final paraMedico = medico != null && cita.medicoId == medico.id;
      final paraPaciente = paciente != null && cita.pacienteId == paciente.id;
      if (!paraMedico && !paraPaciente) continue;
      final clave = '${cita.id}|${cita.inicio!.toIso8601String()}';
      if (!vistas.add(clave) || primera) continue;
      final cuando = '${etiquetaDia(cita.inicio!, hoy)} ${horaDe(cita.inicio!)}';
      final lugar = cita.clinica.trim().isEmpty ? '' : ' en ${cita.clinica}';
      final video = cita.videollamada ? ' Videollamada.' : '';
      final doctor = cita.medicoId.isEmpty ? '' : ' con ${nombreMedico(cita.medicoId)}';
      frescos.add(AvisoCita(
        clave: clave,
        titulo: paraMedico ? 'Nueva cita en tu agenda' : 'Cita agendada',
        cuerpo: paraMedico
            ? 'Cita con ${nombrePaciente(cita.pacienteId)} el $cuando$lugar.$video'
            : 'Tienes una cita$doctor el $cuando$lugar.$video',
        paraMedico: paraMedico,
      ));
    }
    await prefs.setStringList(claveVistas, vistas.toList());
    if (frescos.isEmpty) return;
    citasNuevas = [...frescos, ...citasNuevas];
    for (final aviso in frescos) {
      await Notificaciones.mostrar(aviso);
    }
    _avisar();
  }

  void marcarMedicamento(String consultaId, int indice, String estatus) {
    _editarConsulta(consultaId, (consulta) {
      if (indice < 0 || indice >= consulta.medicamentos.length) return consulta;
      final actual = consulta.medicamentos[indice];
      final clave = estatus == 'entregado' ? 'surtido' : estatus;
      final lineas = List<MedicamentoLinea>.of(consulta.medicamentos);
      lineas[indice] = actual.copiar(
        estatusEntrega: clave,
        fechaEntrega: clave == 'pendiente' ? '' : (actual.fechaEntrega.isNotEmpty ? actual.fechaEntrega : DateTime.now().toIso8601String()),
      );
      return consulta.copiar(medicamentos: lineas);
    });
  }

  void anotarMedicamento(String consultaId, int indice, String nota) {
    _editarConsulta(consultaId, (consulta) {
      if (indice < 0 || indice >= consulta.medicamentos.length) return consulta;
      final lineas = List<MedicamentoLinea>.of(consulta.medicamentos);
      lineas[indice] = lineas[indice].copiar(notaSurtido: nota.trim());
      return consulta.copiar(medicamentos: lineas);
    });
  }

  void evidenciarMedicamento(String consultaId, int indice, String nombre) {
    final archivo = nombre.trim();
    if (archivo.isEmpty) return;
    _editarConsulta(consultaId, (consulta) {
      if (indice < 0 || indice >= consulta.medicamentos.length) return consulta;
      final lineas = List<MedicamentoLinea>.of(consulta.medicamentos);
      lineas[indice] = lineas[indice].copiar(evidenciaNombre: archivo);
      return consulta.copiar(medicamentos: lineas);
    });
  }

  void actualizarOrden(String consultaId, String ordenId, {String? estatus, String? resultado, String? evidenciaNombre}) {
    _editarConsulta(consultaId, (consulta) {
      final ordenes = [
        for (final orden in consulta.ordenes)
          if (orden.id != ordenId)
            orden
          else
            orden.copiar(
              estatus: estatus,
              resultado: resultado,
              evidenciaNombre: evidenciaNombre,
              fechaResultado: estatus == 'resultado' && orden.fechaResultado.isEmpty ? DateTime.now().toIso8601String() : null,
            ),
      ];
      return consulta.copiar(ordenes: ordenes);
    });
  }

  void aprobarOrden(String consultaId, String ordenId) {
    for (final consulta in consultas) {
      if (consulta.id != consultaId) continue;
      for (final orden in consulta.ordenes) {
        if (orden.id != ordenId) continue;
        actualizarOrden(consultaId, ordenId, estatus: orden.estatus == 'pendiente' ? 'recibida' : 'en_proceso');
        return;
      }
    }
  }

  void guardarResultadoOrden(String consultaId, String ordenId, String resultado) {
    final texto = resultado.trim();
    var conEvidencia = false;
    for (final consulta in consultas) {
      if (consulta.id != consultaId) continue;
      for (final orden in consulta.ordenes) {
        if (orden.id == ordenId) conEvidencia = orden.evidenciaNombre.isNotEmpty;
      }
    }
    actualizarOrden(consultaId, ordenId, resultado: texto, estatus: texto.isNotEmpty || conEvidencia ? 'resultado' : null);
  }

  void evidenciarOrden(String consultaId, String ordenId, String nombre) {
    final archivo = nombre.trim();
    if (archivo.isEmpty) return;
    actualizarOrden(consultaId, ordenId, evidenciaNombre: archivo, estatus: 'resultado');
  }

  Future<bool> guardarNotaConsulta({
    required String consultaId,
    required String motivo,
    required String diagnostico,
    required String plan,
    required String nota,
    String medicamento = '',
    String dosis = '',
    String estudio = '',
  }) {
    _editarConsulta(consultaId, (consulta) {
      final medicamentos = List<MedicamentoLinea>.of(consulta.medicamentos);
      if (medicamento.trim().isNotEmpty) {
        medicamentos.add(MedicamentoLinea(nombre: medicamento.trim(), detalle: dosis.trim()));
      }
      final ordenes = List<OrdenEstudio>.of(consulta.ordenes);
      if (estudio.trim().isNotEmpty) {
        ordenes.add(OrdenEstudio(id: 'o-movil-${DateTime.now().microsecondsSinceEpoch}', tipo: 'Laboratorio', concepto: estudio.trim()));
      }
      return consulta.copiar(
        motivo: motivo.trim(),
        diagnostico: diagnostico.trim(),
        plan: plan.trim(),
        notaClinica: nota.trim(),
        medicamentos: medicamentos,
        ordenes: ordenes,
      );
    }, clinica: true);
    return _esperarConsulta();
  }

  void _editarConsulta(String id, ConsultaClinica Function(ConsultaClinica) cambiar, {bool clinica = false}) {
    final indice = consultas.indexWhere((consulta) => consulta.id == id);
    if (indice < 0) return;
    final anteriores = consultas;
    final paqueteAnterior = _paqueteConsulta.isEmpty ? null : _clon(_paqueteConsulta);
    final copia = List<ConsultaClinica>.of(consultas);
    copia[indice] = cambiar(copia[indice]);
    consultas = copia;
    _reflejarConsulta(consultas[indice], clinica: clinica);
    _avisar();
    final version = ++_versionConsulta;
    final cuerpo = _paqueteConsulta.isEmpty ? null : _clon(_paqueteConsulta);
    _guardadoConsulta = _persistirConsulta(version, anteriores, paqueteAnterior, cuerpo);
  }

  Future<bool> _esperarConsulta() async {
    await _guardadoConsulta;
    return error == null;
  }

  HospitalRed? hospitalPorId(String id) {
    for (final hospital in hospitales) {
      if (hospital.id == id) return hospital;
    }
    return null;
  }

  String nombreEspecialidad(String clave) => catalogoEspecialidad[clave] ?? clave;

  List<Cita> citasDelDia(DateTime dia, {bool incluirCanceladas = false}) {
    final delDia = citas.where((cita) {
      if (cita.inicio == null || !esMismoDia(cita.inicio!, dia)) return false;
      if (!incluirCanceladas && cita.estado == 'cancelada') return false;
      return true;
    }).toList();
    delDia.sort((a, b) => a.inicio!.compareTo(b.inicio!));
    return delDia;
  }

  int contarEstado(DateTime dia, String estado, {bool soloPropias = false}) {
    return citas.where((cita) {
      if (cita.inicio == null || !esMismoDia(cita.inicio!, dia) || cita.estado != estado) return false;
      if (soloPropias && !citaVisible(cita)) return false;
      return true;
    }).length;
  }

  void registrarPasoRecepcion(String citaId) {
    final indice = citas.indexWhere((cita) => cita.id == citaId);
    if (indice < 0) return;
    final siguiente = siguienteEstadoRecepcion(citas[indice].estado);
    if (siguiente == null) return;
    final anteriores = citas;
    final paqueteAnterior = _paqueteAgenda.isEmpty ? null : _clon(_paqueteAgenda);
    final copia = List<Cita>.of(citas);
    copia[indice] = citas[indice].copiar(estado: siguiente);
    citas = copia;
    _reflejarCita(citaId, siguiente);
    _avisar();
    if (demostracion || paqueteAnterior == null) return;
    final cuerpo = _clon(_paqueteAgenda);
    unawaited(_enviar('/agenda', cuerpo).then((ok) {
      if (ok || !identical(citas, copia)) return;
      _paqueteAgenda = paqueteAnterior;
      citas = anteriores;
      _avisar();
    }));
  }

  List<Cita> citasDe(String pacienteId) {
    final propias = citas.where((cita) => cita.pacienteId == pacienteId).toList();
    propias.sort((a, b) {
      final ai = a.inicio ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bi = b.inicio ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bi.compareTo(ai);
    });
    return propias;
  }

  List<Medico> medicosDe(String hospitalId) {
    return medicos.where((medico) => medico.hospitales.contains(hospitalId)).toList();
  }

  List<Paciente> get pacientesVisibles {
    if (demostracion || esAdministrador || modulo != ModuloApp.doctor) return pacientes;
    final medico = medicoDeSesion;
    if (medico == null) return const [];
    final ids = citas.where((cita) => cita.medicoId == medico.id).map((cita) => cita.pacienteId).toSet();
    return pacientes.where((paciente) => paciente.medicoId == medico.id || ids.contains(paciente.id)).toList();
  }

  Future<void> _cuadrarModulo() async {
    if (demostracion) return;
    final permitidos = modulosPermitidos;
    if (modulo != null && !permitidos.contains(modulo)) {
      modulo = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_claveModulo);
    }
    if (modulo == null && permitidos.length == 1) {
      await elegirModulo(permitidos.single);
      return;
    }
    _avisar();
  }

  List<Paciente> buscarPacientes(String consulta) {
    final base = modulo == ModuloApp.doctor ? pacientesVisibles : pacientes;
    if (consulta.trim().isEmpty) return base;
    final palabras = limpio(consulta)
        .split(RegExp(r'\s+'))
        .where((palabra) => palabra.length > 1 && !_ruido.contains(palabra))
        .toList();
    if (palabras.isEmpty) return [];
    return base.where((paciente) {
      final datos = limpio(
        [
          paciente.nombre,
          paciente.apellido,
          paciente.segundoApellido,
          paciente.alias,
          paciente.curp,
          paciente.telefono,
          paciente.correo,
          paciente.regionIndep,
          paciente.afiliacion,
          paciente.alergias.join(' '),
        ].join(' '),
      );
      return palabras.every(datos.contains);
    }).toList();
  }

  Future<bool> guardarFotoPaciente(String pacienteId, String dataUrl) async {
    final indice = pacientes.indexWhere((paciente) => paciente.id == pacienteId);
    if (indice < 0) return false;
    if (demostracion) return true;
    if (_paquetePaciente.isEmpty) return false;
    final anterior = _clon(_paquetePaciente);
    final crudos = _paquetePaciente['pacientes'];
    if (crudos is! List) return false;
    var encontrado = false;
    for (final item in crudos) {
      if (item is Map && cadena(item['id']) == pacienteId) {
        item['foto'] = dataUrl;
        encontrado = true;
      }
    }
    if (!encontrado) return false;
    pacientes = lista(_paquetePaciente['pacientes'], Paciente.fromJson);
    _avisar();
    final ok = await _enviar('/paciente', _paquetePaciente);
    if (!ok) {
      _paquetePaciente = anterior;
      pacientes = lista(anterior['pacientes'], Paciente.fromJson);
      _avisar();
    }
    return ok;
  }

  Future<bool> moverTraslado(
    String id, {
    required String estatus,
    String hospitalAmbulanciaId = '',
    String hospitalDestinoId = '',
    String nota = '',
  }) async {
    return _moverCampo(
      paquete: _paqueteTraslado,
      clave: 'traslados',
      ruta: '/traslado',
      id: id,
      cambios: {
        'estatus': estatus,
        if (hospitalAmbulanciaId.isNotEmpty) 'hospitalAmbulanciaId': hospitalAmbulanciaId,
        if (hospitalDestinoId.isNotEmpty) 'hospitalDestinoId': hospitalDestinoId,
        if (estatus == 'asignado') 'fechaAsignado': _ahoraLocal(),
        if (estatus == 'en_camino') 'fechaSalida': _ahoraLocal(),
        if (estatus == 'entregado') 'fechaLlegada': _ahoraLocal(),
        if (estatus == 'cerrado') 'fechaCierre': _ahoraLocal(),
        if (estatus == 'cerrado' && nota.trim().isNotEmpty) 'notaCierre': nota.trim(),
      },
      nota: nota,
      aplicarLocal: () {
        traslados = [
          for (final traslado in traslados)
            if (traslado.id != id)
              traslado
            else
              TrasladoCampo(
                id: traslado.id,
                pacienteId: traslado.pacienteId,
                motivo: traslado.motivo,
                estatus: estatus,
                folio: traslado.folio,
                direccion: traslado.direccion,
                referencia: traslado.referencia,
                telefonoContacto: traslado.telefonoContacto,
                hospitalAmbulanciaId: hospitalAmbulanciaId.isEmpty ? traslado.hospitalAmbulanciaId : hospitalAmbulanciaId,
                hospitalDestinoId: hospitalDestinoId.isEmpty ? traslado.hospitalDestinoId : hospitalDestinoId,
                latitud: traslado.latitud,
                longitud: traslado.longitud,
                hoja: traslado.hoja,
                bitacora: [
                  ...traslado.bitacora,
                  if (nota.trim().isNotEmpty) LineaBitacora(cuando: _ahoraLocal(), texto: nota.trim()),
                ],
              ),
        ];
      },
      leer: () => traslados = lista(_paqueteTraslado['traslados'], TrasladoCampo.fromJson),
      restaurar: (anterior) {
        _paqueteTraslado = anterior;
        traslados = lista(anterior['traslados'], TrasladoCampo.fromJson);
      },
    );
  }

  Future<bool> guardarHojaIngreso(String id, HojaIngreso hoja) async {
    final cuando = _ahoraLocal();
    List<LineaBitacora> unir(List<LineaBitacora> actuales) {
      final previas = [for (final linea in actuales) if (!esLineaHoja(linea.texto)) linea];
      if (!hoja.tieneDatos) return previas;
      return [...previas, LineaBitacora(cuando: cuando, texto: textoHoja(hoja))];
    }

    if (demostracion || _paqueteTraslado.isEmpty) {
      final existe = traslados.any((traslado) => traslado.id == id);
      if (!existe) return false;
      traslados = [
        for (final traslado in traslados)
          if (traslado.id != id)
            traslado
          else
            TrasladoCampo(
              id: traslado.id,
              pacienteId: traslado.pacienteId,
              motivo: traslado.motivo,
              estatus: traslado.estatus,
              folio: traslado.folio,
              direccion: traslado.direccion,
              referencia: traslado.referencia,
              telefonoContacto: traslado.telefonoContacto,
              hospitalAmbulanciaId: traslado.hospitalAmbulanciaId,
              hospitalDestinoId: traslado.hospitalDestinoId,
              latitud: traslado.latitud,
              longitud: traslado.longitud,
              bitacora: unir(traslado.bitacora),
              hoja: hoja.tieneDatos ? hoja : const HojaIngreso(),
            ),
      ];
      _avisar();
      return true;
    }
    final anterior = _clon(_paqueteTraslado);
    final fila = _fila(_paqueteTraslado, 'traslados', id);
    if (fila == null) {
      error = 'No encontré el traslado en el consultorio.';
      _avisar();
      return false;
    }
    final previas = fila['bitacora'];
    final crudas = previas is List ? previas.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList() : <Map<String, dynamic>>[];
    final siguientes = [
      for (final item in crudas)
        if (!esLineaHoja(cadena(item['texto']))) item,
      if (hoja.tieneDatos) {'cuando': cuando, 'texto': textoHoja(hoja), 'usuario': sesion?.nombre ?? ''},
    ];
    fila['bitacora'] = siguientes;
    traslados = lista(_paqueteTraslado['traslados'], TrasladoCampo.fromJson);
    _avisar();
    final ok = await _enviar('/traslado', _clon(_paqueteTraslado));
    if (!ok) {
      _paqueteTraslado = anterior;
      traslados = lista(anterior['traslados'], TrasladoCampo.fromJson);
      _avisar();
    }
    return ok;
  }

  Future<bool> realizarCirugia(String id, {required String fecha, required String nota, String complicaciones = ''}) async {
    final texto = nota.trim();
    if (fecha.trim().isEmpty || texto.isEmpty) return false;
    return _moverCampo(
      paquete: _paqueteCirugia,
      clave: 'cirugias',
      ruta: '/cirugia',
      id: id,
      cambios: {
        'estatus': 'realizada',
        'fechaRealizada': fecha.trim(),
        'notaQuirurgica': texto,
        'complicaciones': complicaciones.trim(),
      },
      nota: 'Realizada. $texto',
      aplicarLocal: () {
        cirugias = [
          for (final cirugia in cirugias)
            if (cirugia.id != id)
              cirugia
            else
              CirugiaCampo(
                id: cirugia.id,
                pacienteId: cirugia.pacienteId,
                concepto: cirugia.concepto,
                estatus: 'realizada',
                folio: cirugia.folio,
                fechaProgramada: cirugia.fechaProgramada,
                notaQuirurgica: texto,
                complicaciones: complicaciones.trim(),
                hospitalId: cirugia.hospitalId,
              ),
        ];
      },
      leer: () => cirugias = lista(_paqueteCirugia['cirugias'], CirugiaCampo.fromJson),
      restaurar: (anterior) {
        _paqueteCirugia = anterior;
        cirugias = lista(anterior['cirugias'], CirugiaCampo.fromJson);
      },
    );
  }

  List<Mensaje> get avisos {
    final recientes = mensajes.where((mensaje) => mensaje.de == 'paciente' && mensaje.texto.isNotEmpty).toList();
    recientes.sort((a, b) {
      final ac = a.cuando ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bc = b.cuando ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bc.compareTo(ac);
    });
    return recientes.take(5).toList();
  }

  Future<void> _leerOpcional(String ruta, void Function(Map<String, dynamic> json) aplicar) async {
    try {
      final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
      aplicar(Map<String, dynamic>.from(await api.get(ruta)));
    } on ConsultorioException {
      // Consulta, traslado y cirugía son opcionales. Un 404 no debe tapar la agenda ni las listas.
    } catch (_) {}
  }

  Map<String, dynamic> _clon(Map<String, dynamic> origen) {
    final copia = jsonDecode(jsonEncode(origen));
    if (copia is Map<String, dynamic>) return copia;
    return Map<String, dynamic>.from(copia as Map);
  }

  Future<bool> _enviar(String ruta, Map<String, dynamic> cuerpo) async {
    try {
      origen = origen.isEmpty ? await ApiConfig.leer() : origen;
      final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
      await api.put(ruta, cuerpo);
      if (error != null) {
        error = null;
        _avisar();
      }
      return true;
    } on ConsultorioException catch (e) {
      error = e.mensaje;
      _avisar();
      return false;
    } catch (_) {
      error = 'No se pudo guardar en el consultorio.';
      _avisar();
      return false;
    }
  }

  Future<void> _persistirConsulta(
    int version,
    List<ConsultaClinica> anteriores,
    Map<String, dynamic>? paqueteAnterior,
    Map<String, dynamic>? cuerpo,
  ) async {
    if (demostracion || paqueteAnterior == null || cuerpo == null) return;
    final ok = await _enviar('/consulta', cuerpo);
    if (!ok && version == _versionConsulta) {
      consultas = anteriores;
      _paqueteConsulta = paqueteAnterior;
      _avisar();
    }
  }

  void _reflejarConsulta(ConsultaClinica consulta, {required bool clinica}) {
    final fila = _fila(_paqueteConsulta, 'consultas', consulta.id);
    if (fila == null) return;
    final previosMed = fila['medicamentos'] is List ? fila['medicamentos'] as List : const [];
    fila['medicamentos'] = [
      for (var j = 0; j < consulta.medicamentos.length; j++)
        _lineaMedicamento(j < previosMed.length ? previosMed[j] : null, consulta.medicamentos[j]),
    ];
    final previosOrd = fila['ordenes'] is List ? fila['ordenes'] as List : const [];
    final porId = <String, Map<String, dynamic>>{};
    for (final item in previosOrd) {
      final previo = mapa(item);
      if (cadena(previo['id']).isNotEmpty) porId[cadena(previo['id'])] = previo;
    }
    fila['ordenes'] = [
      for (final orden in consulta.ordenes) _lineaOrden(porId[orden.id], orden),
    ];
    if (!clinica) return;
    fila['motivo'] = consulta.motivo;
    fila['plan'] = consulta.plan;
    fila['notaClinica'] = consulta.notaClinica;
    fila['diagnosticoTexto'] = consulta.diagnostico;
  }

  Map<String, dynamic> _lineaMedicamento(dynamic previo, MedicamentoLinea linea) {
    final base = mapa(previo);
    return {
      ...base,
      'nombre': linea.nombre,
      'indicacion': linea.indicacion,
      'estatusEntrega': linea.estatusEntrega,
      'notaSurtido': linea.notaSurtido,
      'evidenciaNombre': linea.evidenciaNombre,
      'fechaEntrega': linea.fechaEntrega,
      if (base.isEmpty && linea.detalle.isNotEmpty) 'dosis': linea.detalle,
    };
  }

  Map<String, dynamic> _lineaOrden(Map<String, dynamic>? previo, OrdenEstudio orden) {
    return {
      ...?previo,
      'id': orden.id,
      'tipo': orden.tipo,
      'concepto': orden.concepto,
      'indicacion': orden.indicacion,
      'estatus': orden.estatus,
      'resultado': orden.resultado,
      'evidenciaNombre': orden.evidenciaNombre,
      'fechaResultado': orden.fechaResultado,
      'folio': orden.folio,
      if (orden.lugar.isNotEmpty) 'laboratorio': orden.lugar,
    };
  }

  void _reflejarCita(String citaId, String estado) {
    if (_paqueteAgenda.isEmpty) return;
    _fila(_paqueteAgenda, 'citas', citaId)?['estado'] = estado;
    final texto = estado == 'confirmada' ? 'Cita confirmada desde recepción.' : 'Llegada registrada. Pasa con el doctor.';
    final linea = {
      'id': 'hi-movil-${DateTime.now().microsecondsSinceEpoch}',
      'citaId': citaId,
      'cuando': DateTime.now().toIso8601String(),
      'texto': texto,
    };
    final historial = _paqueteAgenda['historial'];
    if (historial is List) {
      historial.add(linea);
    } else {
      _paqueteAgenda['historial'] = [linea];
    }
  }

  Map<String, dynamic>? _fila(Map<String, dynamic> paquete, String clave, String id) {
    final crudos = paquete[clave];
    if (crudos is! List) return null;
    for (var i = 0; i < crudos.length; i++) {
      final item = crudos[i];
      if (item is! Map || cadena(item['id']) != id) continue;
      if (item is Map<String, dynamic>) return item;
      final copia = Map<String, dynamic>.from(item);
      crudos[i] = copia;
      return copia;
    }
    return null;
  }

  void _anotarBitacora(Map<String, dynamic> fila, String texto) {
    final linea = {'cuando': DateTime.now().toIso8601String(), 'texto': texto, 'usuario': sesion?.nombre ?? ''};
    final previa = fila['bitacora'];
    if (previa is List) {
      previa.add(linea);
    } else {
      fila['bitacora'] = [linea];
    }
  }

  String _ahoraLocal() {
    final momento = DateTime.now();
    String dos(int valor) => valor.toString().padLeft(2, '0');
    return '${momento.year}-${dos(momento.month)}-${dos(momento.day)}T${dos(momento.hour)}:${dos(momento.minute)}';
  }

  Future<bool> _moverCampo({
    required Map<String, dynamic> paquete,
    required String clave,
    required String ruta,
    required String id,
    required Map<String, dynamic> cambios,
    required String nota,
    required void Function() aplicarLocal,
    required void Function() leer,
    required void Function(Map<String, dynamic> anterior) restaurar,
  }) async {
    if (demostracion || paquete.isEmpty) {
      aplicarLocal();
      _avisar();
      return true;
    }
    final anterior = _clon(paquete);
    final fila = _fila(paquete, clave, id);
    if (fila == null) {
      error = 'No encontré el registro en el consultorio.';
      _avisar();
      return false;
    }
    for (final entrada in cambios.entries) {
      fila[entrada.key] = entrada.value;
    }
    if (nota.trim().isNotEmpty) _anotarBitacora(fila, nota.trim());
    leer();
    _avisar();
    final ok = await _enviar(ruta, _clon(paquete));
    if (!ok) {
      restaurar(anterior);
      _avisar();
    }
    return ok;
  }

  static const _seguimientoInasistencia = 'Seguimiento de inasistencia: ';
  static const _seguimientoInasistenciaCerrado = 'Seguimiento de inasistencia (cerrado): ';

  List<Map<String, dynamic>> _notasAgenda() {
    final crudo = _paqueteAgenda['historial'];
    if (crudo is List) {
      return [for (final item in crudo) if (item is Map) Map<String, dynamic>.from(item)];
    }
    return _historialSuelto;
  }

  void _anotarHistorial(String citaId, String texto) {
    final linea = {
      'id': 'hi-movil-${DateTime.now().microsecondsSinceEpoch}',
      'citaId': citaId,
      'cuando': DateTime.now().toIso8601String(),
      'texto': texto,
    };
    if (_paqueteAgenda.isNotEmpty) {
      final historial = _paqueteAgenda['historial'];
      if (historial is List) {
        historial.add(linea);
      } else {
        _paqueteAgenda['historial'] = [linea];
      }
    } else {
      _historialSuelto.add(linea);
    }
  }

  List<({Cita cita, int intentos})> inasistenciasPorReagendar() {
    final limite = DateTime.now().subtract(const Duration(days: 30));
    final notas = _notasAgenda();
    final casos = <({Cita cita, int intentos})>[];
    for (final cita in citas) {
      if (cita.estado != 'inasistencia' || cita.inicio == null || cita.inicio!.isBefore(limite)) continue;
      final propias = notas.where((nota) => cadena(nota['citaId']) == cita.id).toList();
      if (propias.any((nota) => cadena(nota['texto']).startsWith(_seguimientoInasistenciaCerrado))) continue;
      final tienePosterior = citas.any(
        (otra) =>
            otra.id != cita.id &&
            otra.pacienteId == cita.pacienteId &&
            otra.estado != 'cancelada' &&
            otra.estado != 'inasistencia' &&
            otra.inicio != null &&
            otra.inicio!.isAfter(cita.inicio!),
      );
      if (tienePosterior) continue;
      final intentos = propias.where((nota) => cadena(nota['texto']).startsWith(_seguimientoInasistencia)).length;
      casos.add((cita: cita, intentos: intentos));
    }
    casos.sort((a, b) => (b.cita.inicio ?? DateTime(2000)).compareTo(a.cita.inicio ?? DateTime(2000)));
    return casos;
  }

  Future<bool> seguirInasistencia(String citaId, String resultado, {required bool cierra}) async {
    final texto = resultado.trim();
    if (texto.isEmpty) return false;
    final anteriores = citas;
    final paqueteAnterior = _paqueteAgenda.isEmpty ? null : _clon(_paqueteAgenda);
    _anotarHistorial(citaId, '${cierra ? _seguimientoInasistenciaCerrado : _seguimientoInasistencia}$texto');
    _avisar();
    if (demostracion || paqueteAnterior == null) return true;
    final ok = await _enviar('/agenda', _clon(_paqueteAgenda));
    if (!ok) {
      _paqueteAgenda = paqueteAnterior;
      citas = anteriores;
      _avisar();
    }
    return ok;
  }

  Future<bool> reagendarInasistencia(String citaId, DateTime inicio) async {
    final indice = citas.indexWhere((cita) => cita.id == citaId);
    if (indice < 0) return false;
    final cita = citas[indice];
    final minutos = cita.fin != null && cita.inicio != null ? cita.fin!.difference(cita.inicio!).inMinutes : 30;
    final fin = inicio.add(Duration(minutes: minutos <= 0 ? 30 : minutos));
    final id = 'c-movil-${DateTime.now().microsecondsSinceEpoch}';
    final nueva = Cita(
      id: id,
      pacienteId: cita.pacienteId,
      clinica: cita.clinica,
      inicio: inicio,
      fin: fin,
      estado: 'no_confirmada',
      motivo: cita.motivo.isEmpty ? 'Reagendada' : 'Reagendada. ${cita.motivo}',
      notas: cita.notas,
      videollamada: cita.videollamada,
      videollamadaUrl: '',
      pacienteNuevo: false,
      folio: '',
      tipoServicio: cita.tipoServicio,
      medicoId: cita.medicoId,
      origen: 'agenda',
      creadoPor: sesion?.nombre ?? '',
    );
    final anteriores = citas;
    final paqueteAnterior = _paqueteAgenda.isEmpty ? null : _clon(_paqueteAgenda);
    citas = [...citas, nueva];
    if (_paqueteAgenda.isNotEmpty) {
      final crudas = _paqueteAgenda['citas'];
      final base = _fila(_paqueteAgenda, 'citas', citaId);
      final copia = <String, dynamic>{...?base};
      copia['id'] = id;
      copia['inicio'] = _isoLocal(inicio);
      copia['fin'] = _isoLocal(fin);
      copia['estado'] = 'no_confirmada';
      copia['folio'] = '';
      copia['motivo'] = nueva.motivo;
      if (crudas is List) {
        crudas.add(copia);
      } else {
        _paqueteAgenda['citas'] = [copia];
      }
    }
    _anotarHistorial(citaId, '${_seguimientoInasistenciaCerrado}Reagendada');
    _anotarHistorial(id, 'Cita reagendada desde una inasistencia.');
    _avisar();
    if (demostracion || paqueteAnterior == null) return true;
    final ok = await _enviar('/agenda', _clon(_paqueteAgenda));
    if (!ok) {
      _paqueteAgenda = paqueteAnterior;
      citas = anteriores;
      _avisar();
    }
    return ok;
  }

  static const notaCat = 'Agendada por CAT por teléfono';

  List<HospitalRed> get consultoriosAgenda {
    return hospitales.where((hospital) {
      final estatus = limpio(hospital.estatus);
      final tipo = limpio(hospital.tipo);
      final rubro = limpio(hospital.rubro);
      return estatus != 'inactivo' && tipo != 'aseguradora' && rubro != 'farmacia' && rubro != 'gabinete_laboratorio';
    }).toList();
  }

  bool medicoVigente(Medico medico) => limpio(medico.estatus) != 'inactivo';

  List<HuecoLibre> huecosDe(String medicoId, String hospitalId, {int dias = 14}) {
    HospitalRed? hospital;
    for (final sede in hospitales) {
      if (sede.id == hospitalId) hospital = sede;
    }
    if (hospital == null) return const [];
    return horariosLibres(
      medicoId: medicoId,
      hospitalId: hospitalId,
      hospitalNombre: hospital.nombre,
      agendas: agendas,
      citas: citas,
      bloqueos: bloqueos,
      dias: dias,
    );
  }

  List<Paciente> buscarDerechohabientes(String consulta) {
    final palabras = limpio(consulta).split(RegExp(r'\s+')).where((parte) => parte.length > 1).toList();
    final digitos = consulta.replaceAll(RegExp(r'\D'), '');
    if (palabras.isEmpty && digitos.length < 2) return const [];
    return pacientes.where((paciente) {
      final texto = limpio('${paciente.nombreCompleto} ${paciente.alias} ${paciente.curp} ${paciente.correo} ${paciente.afiliacion} ${paciente.telefono}');
      final numeros = '${paciente.telefono}${paciente.afiliacion}'.replaceAll(RegExp(r'\D'), '');
      final porPalabra = palabras.isNotEmpty && palabras.every(texto.contains);
      final porDigito = digitos.length >= 2 && numeros.contains(digitos);
      return porPalabra || porDigito;
    }).take(12).toList();
  }

  List<Cita> get llamadasSinAgendar {
    final activos = pacientes.map((paciente) => paciente.id).toSet();
    return citas.where((cita) => cita.inicio == null && cita.estado != 'cancelada' && activos.contains(cita.pacienteId)).toList();
  }

  List<Cita> agendadasHoyPorCat() {
    final hoy = DateTime.now();
    final ids = _notasAgenda().where((nota) {
      final cuando = fechaHora(nota['cuando']);
      return cadena(nota['texto']).startsWith(notaCat) && cuando != null && esMismoDia(cuando, hoy);
    }).map((nota) => cadena(nota['citaId'])).toSet();
    final hechas = citas.where((cita) => ids.contains(cita.id) && cita.estado != 'cancelada').toList();
    hechas.sort((a, b) => (a.inicio ?? DateTime(2000)).compareTo(b.inicio ?? DateTime(2000)));
    return hechas;
  }

  Future<({bool ok, String aviso})> agendarDesdeCat({
    required String pacienteId,
    required String hospitalId,
    required String medicoId,
    required DateTime inicio,
    required DateTime fin,
    required String servicio,
    required String motivo,
    required bool teleconsulta,
    String llamadaId = '',
  }) async {
    final paciente = porId(pacienteId);
    HospitalRed? hospital;
    Medico? medico;
    for (final sede in consultoriosAgenda) {
      if (sede.id == hospitalId) hospital = sede;
    }
    for (final item in medicos) {
      if (item.id == medicoId) medico = item;
    }
    if (paciente == null || hospital == null || medico == null) {
      return (ok: false, aviso: 'Elige al derechohabiente, el hospital y el médico.');
    }
    final sede = hospital;
    final doctor = medico;
    if (!inicio.isBefore(fin)) {
      return (ok: false, aviso: 'Ese horario no es válido.');
    }
    final ocupado = citas.any(
      (cita) =>
          cita.id != llamadaId &&
          cita.medicoId == medicoId &&
          cita.estado != 'cancelada' &&
          cita.inicio != null &&
          inicio.isBefore(cita.fin ?? cita.inicio!.add(const Duration(minutes: 30))) &&
          cita.inicio!.isBefore(fin),
    );
    if (ocupado) {
      return (ok: false, aviso: 'Ese horario acaba de ser ocupado. Elige otro.');
    }
    var enlace = '';
    var sinMeet = false;
    if (teleconsulta && !demostracion) {
      try {
        origen = origen.isEmpty ? await ApiConfig.leer() : origen;
        final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
        enlace = await api.crearMeet(
          folio: llamadaId.isEmpty ? 'cat-${inicio.millisecondsSinceEpoch}' : llamadaId,
          inicio: inicio.toIso8601String(),
          fin: fin.toIso8601String(),
          resumen: 'Teleconsulta CAT · ${paciente.nombreCompleto}',
        );
      } catch (_) {
        sinMeet = true;
      }
    } else if (teleconsulta) {
      sinMeet = true;
    }
    final id = llamadaId.isEmpty ? 'c-movil-${DateTime.now().microsecondsSinceEpoch}' : llamadaId;
    final motivoTexto = motivo.trim().isEmpty ? (teleconsulta ? 'Teleconsulta agendada por CAT' : 'Cita agendada por CAT') : motivo.trim();
    final nueva = Cita(
      id: id,
      pacienteId: pacienteId,
      clinica: sede.nombre,
      inicio: inicio,
      fin: fin,
      estado: 'confirmada',
      motivo: motivoTexto,
      notas: '',
      videollamada: teleconsulta,
      videollamadaUrl: enlace,
      pacienteNuevo: false,
      folio: '',
      tipoServicio: servicio,
      medicoId: medicoId,
      origen: 'agenda',
      creadoPor: sesion?.nombre ?? 'Call center',
    );
    final anteriores = citas;
    final paqueteAnterior = _paqueteAgenda.isEmpty ? null : _clon(_paqueteAgenda);
    if (llamadaId.isEmpty) {
      citas = [...citas, nueva];
    } else {
      citas = [for (final cita in citas) if (cita.id == llamadaId) nueva else cita];
    }
    if (paqueteAnterior != null) {
      final fila = llamadaId.isEmpty ? <String, dynamic>{} : (_fila(_paqueteAgenda, 'citas', llamadaId) ?? <String, dynamic>{});
      fila['id'] = id;
      fila['pacienteId'] = pacienteId;
      fila['clinica'] = sede.nombre;
      fila['medicoId'] = medicoId;
      fila['inicio'] = _isoLocal(inicio);
      fila['fin'] = _isoLocal(fin);
      fila['estado'] = 'confirmada';
      fila['motivo'] = motivoTexto;
      fila['tipoServicio'] = servicio;
      fila['videollamada'] = teleconsulta;
      fila['videollamadaUrl'] = enlace;
      fila['pacienteNuevo'] = false;
      fila['origen'] = 'agenda';
      fila['creadoPor'] = sesion?.nombre ?? 'Call center';
      if (llamadaId.isEmpty) {
        final crudas = _paqueteAgenda['citas'];
        if (crudas is List) {
          crudas.add(fila);
        } else {
          _paqueteAgenda['citas'] = [fila];
        }
      }
      final clinicas = _paqueteAgenda['clinicas'];
      final yaEsta = clinicas is List && clinicas.any((item) => item is Map && cadena(item['nombre']) == sede.nombre);
      if (!yaEsta && sede.nombre.isNotEmpty) {
        final listaClinicas = clinicas is List ? clinicas : <dynamic>[];
        listaClinicas.add({'id': 'cx-${DateTime.now().microsecondsSinceEpoch}', 'nombre': sede.nombre});
        _paqueteAgenda['clinicas'] = listaClinicas;
      }
    }
    if (enlace.isNotEmpty) salas[id] = enlace;
    _anotarHistorial(id, 'CAT: el paciente no refirió síntomas de alarma antes de agendar.');
    _anotarHistorial(id, '$notaCat: $servicio${teleconsulta ? ' (teleconsulta)' : ''}, ${sede.nombre}, ${doctor.nombreCompleto}.');
    if (enlace.isNotEmpty) _anotarHistorial(id, 'Liga de Meet generada al agendar: $enlace');
    _avisar();
    if (demostracion || paqueteAnterior == null) {
      return (ok: true, aviso: _textoAgenda(nueva, paciente, doctor, enlace, sinMeet));
    }
    final ok = await _enviar('/agenda', _clon(_paqueteAgenda));
    if (!ok) {
      _paqueteAgenda = paqueteAnterior;
      citas = anteriores;
      _avisar();
      return (ok: false, aviso: error ?? 'No se pudo guardar la cita.');
    }
    return (ok: true, aviso: _textoAgenda(nueva, paciente, doctor, enlace, sinMeet));
  }

  String _textoAgenda(Cita cita, Paciente paciente, Medico medico, String enlace, bool sinMeet) {
    final cuando = cita.inicio == null ? '' : '${fechaLarga(cita.inicio!)} a las ${horaDe(cita.inicio!)}';
    final base = '${cita.videollamada ? 'Teleconsulta' : 'Cita'} agendada: ${paciente.nombreCompleto}, $cuando con ${medico.nombreCompleto}.';
    if (enlace.isNotEmpty) return '$base Meet: $enlace';
    if (sinMeet && cita.videollamada) return '$base La cita quedó como teleconsulta, pero no se generó la liga de Meet.';
    return base;
  }

  Future<({bool ok, String aviso})> reservarHueco({
    required String nombre,
    required String telefono,
    required String hospitalId,
    required String medicoId,
    required DateTime inicio,
    required DateTime fin,
  }) async {
    final limpioNombre = nombre.trim();
    if (limpioNombre.isEmpty) return (ok: false, aviso: 'Escribe el nombre y elige un horario.');
    HospitalRed? hospital;
    Medico? medico;
    for (final sede in consultoriosAgenda) {
      if (sede.id == hospitalId) hospital = sede;
    }
    for (final item in medicos) {
      if (item.id == medicoId) medico = item;
    }
    if (hospital == null || medico == null) return (ok: false, aviso: 'Elige un horario de un consultorio con médico.');
    final partes = limpioNombre.split(RegExp(r'\s+'));
    final idPaciente = 'p-movil-${DateTime.now().microsecondsSinceEpoch}';
    final paciente = Paciente(
      id: idPaciente,
      nombre: partes.first,
      apellido: partes.length > 1 ? partes.sublist(1).join(' ') : 'Reserva',
      segundoApellido: '',
      alias: '',
      curp: '',
      telefono: telefono.trim(),
      correo: '',
      sexo: '',
      fechaNacimiento: '',
      tipoSangre: '',
      direccion: '',
      ocupacion: '',
      alergias: const [],
      seguros: const [],
      contactos: const [],
    );
    final id = 'c-movil-${DateTime.now().microsecondsSinceEpoch}';
    final cita = Cita(
      id: id,
      pacienteId: idPaciente,
      clinica: hospital.nombre,
      inicio: inicio,
      fin: fin,
      estado: 'no_confirmada',
      motivo: 'Reserva desde el teléfono',
      notas: '',
      videollamada: false,
      videollamadaUrl: '',
      pacienteNuevo: true,
      folio: '',
      tipoServicio: 'Médico general',
      medicoId: medicoId,
      etiquetas: 'telefono',
      origen: 'agenda',
      creadoPor: sesion?.nombre ?? 'Recepción',
    );
    final pacientesAnteriores = pacientes;
    final citasAnteriores = citas;
    final paquetePaciente = _paquetePaciente.isEmpty ? null : _clon(_paquetePaciente);
    final paqueteAgenda = _paqueteAgenda.isEmpty ? null : _clon(_paqueteAgenda);
    pacientes = [...pacientes, paciente];
    citas = [...citas, cita];
    if (paquetePaciente != null) {
      final fila = <String, dynamic>{
        'id': idPaciente,
        'nombre': paciente.nombre,
        'apellido': paciente.apellido,
        'segundoApellido': '',
        'telefono': paciente.telefono,
        'correo': '',
        'activo': true,
        'recordatorios': true,
        'sinCurp': true,
        'notas': 'Alta rápida desde la reserva del teléfono.',
        'telefonos': paciente.telefono.isEmpty ? <Map<String, dynamic>>[] : [
          {'tipo': 'Móvil', 'lada': '+52', 'numero': paciente.telefono},
        ],
        'contactosEmergencia': <Map<String, dynamic>>[],
        'seguros': <Map<String, dynamic>>[],
        'identificaciones': <Map<String, dynamic>>[],
      };
      final crudos = _paquetePaciente['pacientes'];
      if (crudos is List) {
        crudos.add(fila);
      } else {
        _paquetePaciente['pacientes'] = [fila];
      }
    }
    if (paqueteAgenda != null) {
      final crudas = _paqueteAgenda['citas'];
      final fila = <String, dynamic>{
        'id': id,
        'pacienteId': idPaciente,
        'clinica': hospital.nombre,
        'medicoId': medicoId,
        'inicio': _isoLocal(inicio),
        'fin': _isoLocal(fin),
        'estado': 'no_confirmada',
        'motivo': cita.motivo,
        'etiquetas': 'telefono',
        'videollamada': false,
        'videollamadaUrl': '',
        'tipoServicio': 'Médico general',
        'pacienteNuevo': true,
        'origen': 'agenda',
        'creadoPor': cita.creadoPor,
      };
      if (crudas is List) {
        crudas.add(fila);
      } else {
        _paqueteAgenda['citas'] = [fila];
      }
    }
    _anotarHistorial(id, 'Solicitud desde la reserva del teléfono con ${medico.nombreCompleto}.');
    _avisar();
    if (demostracion || (paquetePaciente == null && paqueteAgenda == null)) {
      return (ok: true, aviso: 'Quedó como cita no confirmada, con ${medico.nombreCompleto}.');
    }
    if (paquetePaciente != null) {
      final okPaciente = await _enviar('/paciente', _clon(_paquetePaciente));
      if (!okPaciente) {
        _paquetePaciente = paquetePaciente;
        if (paqueteAgenda != null) _paqueteAgenda = paqueteAgenda;
        pacientes = pacientesAnteriores;
        citas = citasAnteriores;
        _avisar();
        return (ok: false, aviso: error ?? 'No se pudo guardar al derechohabiente.');
      }
    }
    if (paqueteAgenda != null) {
      final okAgenda = await _enviar('/agenda', _clon(_paqueteAgenda));
      if (!okAgenda) {
        _paqueteAgenda = paqueteAgenda;
        citas = citasAnteriores;
        _avisar();
        return (ok: false, aviso: error ?? 'La persona quedó registrada, pero la cita no se guardó.');
      }
    }
    return (ok: true, aviso: 'Quedó como cita no confirmada, con ${medico.nombreCompleto}.');
  }

  String _isoLocal(DateTime momento) {
    String dos(int valor) => valor.toString().padLeft(2, '0');
    return '${momento.year}-${dos(momento.month)}-${dos(momento.day)}T${dos(momento.hour)}:${dos(momento.minute)}';
  }

  Future<bool> solicitarReferencia({
    required String tipo,
    required String pacienteId,
    required String especialidad,
    required String motivo,
    required String resumen,
    String hospitalDestinoId = '',
    String unidadExterna = '',
    String urgencia = 'ordinaria',
  }) async {
    final especialidadDestino = especialidad.trim();
    final motivoTexto = motivo.trim();
    final resumenTexto = resumen.trim();
    if (pacienteId.isEmpty || especialidadDestino.isEmpty || motivoTexto.isEmpty || resumenTexto.isEmpty) {
      error = 'Elige al paciente y escribe la especialidad, el motivo y el resumen.';
      _avisar();
      return false;
    }
    final medico = medicoDeSesion;
    final id = 'rf-${DateTime.now().microsecondsSinceEpoch}';
    final fila = <String, dynamic>{
      'id': id,
      'folio': '',
      'tipo': tipo == 'interconsulta' ? 'interconsulta' : 'referencia',
      'pacienteId': pacienteId,
      'consultaId': '',
      'citaId': '',
      'casoId': '',
      'medicoSolicitaId': medico?.id ?? '',
      'hospitalOrigenId': medico != null && medico.hospitales.isNotEmpty ? medico.hospitales.first : '',
      'especialidadDestino': especialidadDestino,
      'medicoDestinoId': '',
      'hospitalDestinoId': tipo == 'interconsulta' ? (medico != null && medico.hospitales.isNotEmpty ? medico.hospitales.first : '') : hospitalDestinoId,
      'unidadExterna': tipo == 'referencia' && hospitalDestinoId.isEmpty ? unidadExterna.trim() : '',
      'urgencia': urgencia == 'urgente' ? 'urgente' : 'ordinaria',
      'motivo': motivoTexto,
      'preguntaClinica': '',
      'resumenClinico': resumenTexto,
      'cie10': '',
      'estudios': '',
      'tratamientoActual': '',
      'estatus': 'solicitada',
      'fechaSolicitud': _ahoraLocal(),
      'fechaRecepcion': '',
      'fechaAtencion': '',
      'fechaCierre': '',
      'motivoSalida': '',
      'contrarreferencia': {
        'hallazgos': '',
        'cie10': '',
        'tratamientoRealizado': '',
        'indicaciones': '',
        'seguimiento': '',
        'fecha': '',
        'medicoId': '',
      },
      'bitacora': [
        {'cuando': _ahoraLocal(), 'texto': tipo == 'interconsulta' ? 'Interconsulta solicitada.' : 'Referencia solicitada.', 'usuario': sesion?.nombre ?? ''},
      ],
    };
    final anteriores = referencias;
    final paqueteAnterior = _paqueteReferencia.isEmpty ? null : _clon(_paqueteReferencia);
    referencias = [...referencias, ReferenciaCampo.fromJson(fila)];
    error = null;
    _avisar();
    if (demostracion) return true;
    if (_paqueteReferencia.isEmpty) _paqueteReferencia = {'referencias': []};
    final listaCruda = _paqueteReferencia['referencias'];
    if (listaCruda is List) {
      listaCruda.add(fila);
    } else {
      _paqueteReferencia['referencias'] = [fila];
    }
    final ok = await _enviar('/referencia', {'referencias': [fila]});
    if (!ok) {
      referencias = anteriores;
      if (paqueteAnterior == null) {
        _paqueteReferencia = {};
      } else {
        _paqueteReferencia = paqueteAnterior;
      }
      _avisar();
    }
    return ok;
  }

  Future<bool> moverReferencia(
    String id, {
    required String estatus,
    String motivoSalida = '',
    String hallazgos = '',
    String indicaciones = '',
    String seguimiento = '',
    String nota = '',
  }) {
    final actual = referencias.cast<ReferenciaCampo?>().firstWhere((item) => item?.id == id, orElse: () => null);
    if (actual == null) return Future.value(false);
    final respuesta = {
      'hallazgos': hallazgos.isEmpty ? actual.hallazgos : hallazgos.trim(),
      'indicaciones': indicaciones.isEmpty ? actual.indicaciones : indicaciones.trim(),
      'seguimiento': seguimiento.isEmpty ? actual.seguimiento : seguimiento,
      'cie10': '',
      'tratamientoRealizado': '',
      'fecha': estatus == 'contrarreferida' ? _ahoraLocal() : '',
      'medicoId': medicoDeSesion?.id ?? '',
    };
    return _moverCampo(
      paquete: _paqueteReferencia,
      clave: 'referencias',
      ruta: '/referencia',
      id: id,
      cambios: {
        'estatus': estatus,
        if (motivoSalida.trim().isNotEmpty) 'motivoSalida': motivoSalida.trim(),
        if (estatus == 'recibida') 'fechaRecepcion': _ahoraLocal(),
        if (estatus == 'atendida' || estatus == 'contrarreferida') 'fechaAtencion': _ahoraLocal(),
        if (estatus == 'rechazada' || estatus == 'cancelada' || estatus == 'cerrada') 'fechaCierre': _ahoraLocal(),
        if (estatus == 'contrarreferida') 'contrarreferencia': respuesta,
      },
      nota: nota,
      aplicarLocal: () {
        referencias = [
          for (final item in referencias)
            if (item.id != id)
              item
            else
              ReferenciaCampo(
                id: item.id,
                tipo: item.tipo,
                pacienteId: item.pacienteId,
                especialidadDestino: item.especialidadDestino,
                motivo: item.motivo,
                resumenClinico: item.resumenClinico,
                estatus: estatus,
                folio: item.folio,
                medicoSolicitaId: item.medicoSolicitaId,
                medicoDestinoId: item.medicoDestinoId,
                hospitalOrigenId: item.hospitalOrigenId,
                hospitalDestinoId: item.hospitalDestinoId,
                unidadExterna: item.unidadExterna,
                urgencia: item.urgencia,
                preguntaClinica: item.preguntaClinica,
                hallazgos: hallazgos.isEmpty ? item.hallazgos : hallazgos.trim(),
                indicaciones: indicaciones.isEmpty ? item.indicaciones : indicaciones.trim(),
                seguimiento: seguimiento.isEmpty ? item.seguimiento : seguimiento,
                motivoSalida: motivoSalida.trim().isEmpty ? item.motivoSalida : motivoSalida.trim(),
              ),
        ];
      },
      leer: () => referencias = lista(_paqueteReferencia['referencias'], ReferenciaCampo.fromJson),
      restaurar: (anterior) {
        _paqueteReferencia = anterior;
        referencias = lista(anterior['referencias'], ReferenciaCampo.fromJson);
      },
    );
  }

  void _marcarFirma(String consultaId, String folio, {required bool vigente}) {
    consultas = [
      for (final consulta in consultas)
        if (consulta.id != consultaId) consulta else consulta.copiar(folioReceta: folio, firmaVigente: vigente),
    ];
    final fila = _fila(_paqueteConsulta, 'consultas', consultaId);
    if (fila != null) {
      fila['folioReceta'] = folio;
      fila['firmaReceta'] = vigente ? {'folio': folio, 'cancelada': false} : {'folio': folio, 'cancelada': true};
    }
  }

  Future<String?> firmarReceta(String consultaId, String contrasena) async {
    final clave = contrasena.trim();
    ConsultaClinica? consulta;
    for (final item in consultas) {
      if (item.id == consultaId) consulta = item;
    }
    if (consulta == null) return null;
    if (clave.isEmpty) {
      error = 'Escribe tu contraseña para firmar la receta.';
      _avisar();
      return null;
    }
    if (consulta.diagnostico.trim().isEmpty) {
      error = 'Escribe el diagnóstico antes de firmar.';
      _avisar();
      return null;
    }
    if (consulta.medicamentos.every((linea) => linea.nombre.trim().isEmpty)) {
      error = 'Agrega al menos un medicamento antes de firmar.';
      _avisar();
      return null;
    }
    if (demostracion) {
      _marcarFirma(consultaId, 'RX-DEMO', vigente: true);
      error = null;
      _avisar();
      return 'RX-DEMO';
    }
    final medico = medicoDeSesion;
    final sede = medico != null && medico.hospitales.isNotEmpty ? hospitalPorId(medico.hospitales.first) : null;
    final cedula = (medico?.cedula.isNotEmpty ?? false) ? medico!.cedula : cuentaCedula;
    final institucion = cuentaInstitucion;
    final establecimiento = (sede?.nombre.isNotEmpty ?? false) ? sede!.nombre : cuentaEstablecimiento;
    final domicilio = (sede?.direccion.isNotEmpty ?? false) ? sede!.direccion : cuentaDomicilio;
    if (cedula.isEmpty || institucion.isEmpty || establecimiento.isEmpty || domicilio.isEmpty) {
      error = 'Completa cédula, institución, establecimiento y domicilio del médico en el consultorio antes de firmar.';
      _avisar();
      return null;
    }
    final fila = _fila(_paqueteConsulta, 'consultas', consultaId);
    final paciente = porId(consulta.pacienteId);
    final edad = paciente == null ? null : edadCumplida(paciente.fechaNacimiento);
    try {
      origen = origen.isEmpty ? await ApiConfig.leer() : origen;
      final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
      final respuesta = await api.post('/receta/firmar', {
        'consultaId': consultaId,
        'usuario': (sesion?.email.isNotEmpty ?? false) ? sesion!.email : sesion?.userName ?? '',
        'contrasena': clave,
        'medicoId': medico?.id ?? consulta.medicoId,
        'medico': (medico?.nombreCompleto.isNotEmpty ?? false) ? medico!.nombreCompleto : (sesion?.nombre ?? cuenta),
        'cedula': cedula,
        'institucion': institucion,
        'establecimiento': establecimiento,
        'domicilio': domicilio,
        'paciente': paciente?.nombreCompleto ?? nombrePaciente(consulta.pacienteId),
        'edad': edad == null ? '' : '$edad años',
        'sexo': paciente?.sexo ?? '',
        'cie10': fila == null ? '' : cadena(fila['cie10']),
        'diagnosticoTexto': consulta.diagnostico,
        'otrasIndicaciones': fila == null ? consulta.plan : cadena(fila['otrasIndicaciones']),
        'medicamentos': fila == null ? const [] : fila['medicamentos'] ?? const [],
      });
      final folio = cadena(respuesta['folio']);
      if (folio.isEmpty) {
        error = 'La receta no quedó firmada.';
        _avisar();
        return null;
      }
      _marcarFirma(consultaId, folio, vigente: true);
      error = null;
      _avisar();
      return folio;
    } on ConsultorioException catch (e) {
      error = e.mensaje;
      _avisar();
      return null;
    }
  }

  Future<bool> cancelarFirma(String consultaId, String contrasena, String motivo) async {
    final clave = contrasena.trim();
    final causa = motivo.trim();
    if (clave.isEmpty || causa.isEmpty) {
      error = 'Escribe el motivo y tu contraseña para cancelar la firma.';
      _avisar();
      return false;
    }
    if (demostracion) {
      _marcarFirma(consultaId, '', vigente: false);
      error = null;
      _avisar();
      return true;
    }
    try {
      origen = origen.isEmpty ? await ApiConfig.leer() : origen;
      final api = ConsultorioApi(origen, cabeceras: sesion?.cabeceras ?? const {'Accept': 'application/json'});
      await api.post('/receta/cancelar', {
        'consultaId': consultaId,
        'motivo': causa,
        'usuario': (sesion?.email.isNotEmpty ?? false) ? sesion!.email : sesion?.userName ?? '',
        'contrasena': clave,
      });
      _marcarFirma(consultaId, '', vigente: false);
      error = null;
      _avisar();
      return true;
    } on ConsultorioException catch (e) {
      error = e.mensaje;
      _avisar();
      return false;
    }
  }
}

const _ruido = {'pacientes', 'paciente', 'derechohabientes', 'derechohabiente', 'con', 'que', 'tienen', 'de'};

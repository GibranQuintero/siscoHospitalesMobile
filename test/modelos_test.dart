import 'package:flutter_test/flutter_test.dart';
import 'package:sisco_hospitales_mobile/enlaces.dart';
import 'package:sisco_hospitales_mobile/formato.dart';
import 'package:sisco_hospitales_mobile/services/consultorio_api.dart';
import 'package:sisco_hospitales_mobile/models/hoja_ingreso.dart';
import 'package:sisco_hospitales_mobile/services/recorrido_ambulancia.dart';
import 'package:sisco_hospitales_mobile/models/consultorio.dart';
import 'package:sisco_hospitales_mobile/models/tarjeta_derechohabiente.dart';
import 'package:sisco_hospitales_mobile/services/lectura_qr.dart';
import 'package:sisco_hospitales_mobile/services/sesion.dart';
import 'package:sisco_hospitales_mobile/state/consultorio_store.dart';

void main() {
  test('arma el nombre y las alergias del paciente', () {
    final paciente = Paciente.fromJson({
      'id': 'p1',
      'nombre': 'Ana',
      'apellido': 'López',
      'segundoApellido': 'Ruiz',
      'antecedentes': {
        'alergias': {
          'items': [
            {'alergeno': 'Penicilina'},
          ],
        },
      },
    });
    expect(paciente.nombreCompleto, 'Ana López Ruiz');
    expect(paciente.alergias, ['Penicilina']);
  });

  test('arma la tarjeta de derechohabiente desde la póliza', () {
    final paciente = Paciente.fromJson({
      'id': 'p-ana',
      'nombre': 'Ana',
      'apellido': 'Ríos',
      'seguros': [
        {'aseguradora': 'Seguro ejemplo', 'certificado': 'PX-1001', 'vigenciaHasta': '2027-12-31'},
      ],
    });
    final tarjeta = TarjetaDerechohabiente.de(paciente, DateTime(2026, 11, 18));
    expect(tarjeta.titular, 'Ana Ríos');
    expect(tarjeta.numero, 'PX-1001');
    expect(tarjeta.estado, 'vigente');
    expect(etiquetaTarjeta(tarjeta.estado), 'Vigente');
  });

  test('marca vencida una póliza pasada y usa el expediente sin póliza', () {
    final vencida = TarjetaDerechohabiente.de(
      Paciente.fromJson({
        'id': 'p-bruno',
        'nombre': 'Bruno',
        'apellido': 'Salas',
        'seguro': {'aseguradora': 'Seguro ejemplo', 'certificado': 'PX-1002', 'vigenciaHasta': '2026-11-17'},
      }),
      DateTime(2026, 11, 18),
    );
    expect(vencida.estado, 'vencida');

    final sinPoliza = TarjetaDerechohabiente.de(
      Paciente.fromJson({'id': 'p-clara', 'nombre': 'Clara', 'apellido': 'Nieto'}),
      DateTime(2026, 11, 18),
    );
    expect(sinPoliza.numero, 'p-clara');
    expect(sinPoliza.plan, 'Red SISCO');
    expect(sinPoliza.estado, 'sin_poliza');
  });

  test('lee la cita con la hora del consultorio', () {
    final cita = Cita.fromJson({
      'id': 'c1',
      'pacienteId': 'p1',
      'inicio': '2026-10-27T09:30',
      'estado': 'confirmada',
      'videollamada': 1,
      'pacienteNuevo': false,
    });
    expect(cita.inicio?.hour, 9);
    expect(cita.inicio?.minute, 30);
    expect(cita.videollamada, isTrue);
    expect(etiquetaEstado(cita.estado), 'Confirmada');
  });

  test('toma el token del login de SISCO', () {
    final sesion = interpretarLogin(200, {
      'data': {
        'security': {'token': 'abc'},
        'user': {'id': 15, 'fullname': 'Ana López', 'email': 'ana@sisco.mx', 'twoFactor': false},
      },
    });
    expect(sesion.token, 'abc');
    expect(sesion.idUsuario, '15');
    expect(sesion.nombre, 'Ana López');
    expect(sesion.cabeceras['Authorization'], tokenApiLocal);
    expect(sesion.cabeceras['idUser'], '15');
  });

  test('rechaza el login con verificación en dos pasos', () {
    expect(
      () => interpretarLogin(200, {
        'data': {
          'security': {'token': 'abc'},
          'user': {'twoFactor': true},
        },
      }),
      throwsA(isA<Exception>()),
    );
  });

  test('localhost y el emulador apuntan a este equipo', () {
    expect(hostEnEsteEquipo('http://127.0.0.1:5112/'), 'http://172.16.21.170:5112/');
    expect(hostEnEsteEquipo('http://10.0.2.2:5112/'), 'http://172.16.21.170:5112/');
    expect(hostEnEsteEquipo('localhost:5112'), 'http://172.16.21.170:5112/');
    // En iOS (simulador) localhost es la Mac: se respeta.
    expect(hostEnEsteEquipo('localhost:5112', esIos: true), 'http://localhost:5112/');
    expect(hostEnEsteEquipo('http://127.0.0.1:5112/', esIos: true), 'http://127.0.0.1:5112/');
  });

  test('la agenda arma la misma línea que la web', () {
    final store = ConsultorioStore();
    store.usarDemostracion();
    final cita = store.citas.firstWhere((item) => item.id == 'c-1');
    expect(cita.tipoServicio, 'Médico general');
    expect(cita.medicoId, 'm-1');
    expect(store.lineaAgenda(cita), 'DH-1001 · C-1001 · Centro');
    expect(store.llamadasPendientes.any((item) => item.id == 'c-6'), isTrue);
    expect(store.sedesAgenda, containsAll(['Consultorio Roma', 'Hospital del Valle']));
    store.dispose();
  });

  test('farmacia y laboratorio actualizan el seguimiento local', () {
    final store = ConsultorioStore();
    store.usarDemostracion();
    final consulta = store.consultas.firstWhere((item) => item.id == 'k-ana');
    final indice = consulta.medicamentos.indexWhere((linea) => linea.nombre == 'Losartán');
    store.marcarMedicamento(consulta.id, indice, 'surtido');
    store.anotarMedicamento(consulta.id, indice, 'Lote 18');
    store.evidenciarMedicamento(consulta.id, indice, 'entrega-losartan.jpg');
    final linea = store.consultas.firstWhere((item) => item.id == 'k-ana').medicamentos[indice];
    expect(linea.estatusEntrega, 'surtido');
    expect(linea.notaSurtido, 'Lote 18');
    expect(linea.evidenciaNombre, 'entrega-losartan.jpg');
    expect(linea.fechaEntrega, isNotEmpty);

    store.aprobarOrden('k-ana', 'o-ana-gab');
    final aprobada = store.consultasDe('p-ana').first.ordenes.firstWhere((orden) => orden.id == 'o-ana-gab');
    expect(aprobada.estatus, 'recibida');
    expect(etiquetaOrden(aprobada.estatus), 'Aprobada');

    store.evidenciarOrden('k-bruno', 'o-bruno-gab', 'rx-lumbar.pdf');
    final estudio = store.consultasDe('p-bruno').first.ordenes.first;
    expect(estudio.estatus, 'resultado');
    expect(estudio.evidenciaNombre, 'rx-lumbar.pdf');
    expect(etiquetaOrden(estudio.estatus), 'Con evidencia');

    store.dejarMensaje('p-ana', 'Ya recogí el losartán');
    expect(store.avisos.map((aviso) => aviso.texto), contains('Ya recogí el losartán'));
    store.dispose();
  });

  test('normaliza la URL del API', () {
    expect(normalizarBase('10.0.2.2:5112'), 'http://10.0.2.2:5112/');
    expect(normalizarBase('http://127.0.0.1:5112/api/consultorio/'), 'http://127.0.0.1:5112/');
    expect(normalizarBase('https://api.centraldeoperaciones.com/api/'), 'https://api.centraldeoperaciones.com/');
  });

  test('lee la foto y la consulta que devuelve el API', () {
    final paciente = Paciente.fromJson({'id': 'p1', 'nombre': 'Ana', 'foto': 'data:image/png;base64,YQ=='});
    expect(paciente.foto.startsWith('data:image'), isTrue);
    expect(bytesDeFoto(paciente.foto), isNotNull);
    final consulta = ConsultaClinica.fromJson({
      'id': 'k1',
      'pacienteId': 'p1',
      'motivo': 'Control',
      'notaClinica': 'Estable',
      'diagnosticoTexto': 'HTA',
      'medicamentos': [
        {'nombre': 'Losartán', 'dosis': '50 mg', 'estatusEntrega': 'pendiente'},
      ],
      'ordenes': [
        {'id': 'o1', 'tipo': 'Laboratorio', 'concepto': 'Química', 'estatus': 'pendiente'},
      ],
    });
    expect(consulta.notaClinica, 'Estable');
    expect(consulta.diagnostico, 'HTA');
    expect(consulta.medicamentos.single.detalle, '50 mg');
    expect(consulta.ordenes.single.concepto, 'Química');
  });

  test('el qr de la credencial lleva la identificación del paciente', () {
    final paciente = Paciente.fromJson({'id': 'p-ana', 'nombre': 'Ana', 'apellido': 'Ríos', 'curp': 'RIAX900101MDF', 'tipoSangre': 'A+'});
    final codigo = codigoPaciente(paciente);
    final hallazgo = interpretarCodigo(codigo, pacientes: [paciente], consultas: const []);
    expect(hallazgo.paciente?.id, 'p-ana');
    expect(hallazgo.aviso, isEmpty);
    expect(codigo.contains('"nombre":"Ana"'), isTrue);
    expect(codigo.contains('"apellido":"Ríos"'), isTrue);
    expect(codigo.contains('"curp":"RIAX900101MDF"'), isTrue);
    expect(codigo.contains('"sangre":"A+"'), isTrue);
  });

  test('el qr muestra al paciente aunque no esté cargado en el teléfono', () {
    const codigo = '{"v":1,"t":"P","id":"p-x","nombre":"Luis","apellido":"Paz","curp":"PAZL800101HDF","sangre":"O+"}';
    final hallazgo = interpretarCodigo(codigo, pacientes: const [], consultas: const []);
    expect(hallazgo.paciente?.nombreCompleto, 'Luis Paz');
    expect(hallazgo.paciente?.curp, 'PAZL800101HDF');
    expect(hallazgo.paciente?.tipoSangre, 'O+');
    expect(hallazgo.aviso, isEmpty);
  });

  test('la referencia, la firma y la inasistencia quedan en el recorrido de prueba', () async {
    final store = ConsultorioStore();
    store.usarDemostracion();
    final recibida = await store.moverReferencia('rf-1', estatus: 'recibida', nota: 'Recibida');
    expect(recibida, isTrue);
    expect(store.referencias.single.estatus, 'recibida');
    expect(store.inasistenciasPorReagendar().map((fila) => fila.cita.id), contains('c-ina'));
    final llamada = await store.seguirInasistencia('c-ina', 'No contestó', cierra: false);
    expect(llamada, isTrue);
    expect(store.inasistenciasPorReagendar().single.intentos, 1);
    final folio = await store.firmarReceta('k-ana', 'clave');
    expect(folio, 'RX-DEMO');
    expect(store.consultasDe('p-ana').first.firmaVigente, isTrue);
    store.dispose();
  });

  test('el recorrido de prueba mueve la ambulancia y guarda la nota', () async {
    final store = ConsultorioStore();
    store.usarDemostracion();
    final ok = await store.moverTraslado('t-1', estatus: 'asignado', hospitalAmbulanciaId: 'h-roma', nota: 'Unidad asignada.');
    expect(ok, isTrue);
    expect(store.traslados.single.estatus, 'asignado');
    expect(store.traslados.single.hospitalAmbulanciaId, 'h-roma');
    expect(store.traslados.single.bitacora.single.texto, 'Unidad asignada.');
    expect(store.traslados.single.direccion, 'Roma Norte, Ciudad de México');
    final nota = await store.guardarNotaConsulta(
      consultaId: 'k-ana',
      motivo: 'Control',
      diagnostico: 'HTA',
      plan: 'Seguir losartán',
      nota: 'Sin datos de alarma',
      medicamento: 'Paracetamol',
      dosis: '500 mg',
    );
    expect(nota, isTrue);
    expect(store.consultasDe('p-ana').first.notaClinica, 'Sin datos de alarma');
    expect(store.consultasDe('p-ana').first.medicamentos.map((linea) => linea.nombre), contains('Paracetamol'));
    store.dispose();
  });

  test('el recorrido une la ambulancia con el paciente', () {
    const paciente = PuntoMapa(latitud: 19.42, longitud: -99.16, titulo: 'Paciente', detalle: 'Roma');
    const unidad = PuntoMapa(latitud: 19.41, longitud: -99.17, titulo: 'Ambulancia', detalle: 'Consultorio Roma');
    final ida = armarTramo(estatus: 'en_camino', paciente: paciente, unidad: unidad, hospitalDestino: null);
    expect(ida!.vaPorElPaciente, isTrue);
    expect(ida.salida.detalle, 'Consultorio Roma');
    expect(ida.llegada.detalle, 'Roma');
    final vuelta = armarTramo(
      estatus: 'entregado',
      paciente: paciente,
      unidad: unidad,
      hospitalDestino: const PuntoMapa(latitud: 19.40, longitud: -99.15, titulo: 'Destino', detalle: 'Hospital del Valle'),
    );
    expect(vuelta!.vaPorElPaciente, isFalse);
    expect(vuelta.llegada.detalle, 'Hospital del Valle');
    final ruta = leerRutaOsrm(
      '{"code":"Ok","routes":[{"distance":850,"duration":180,"geometry":{"type":"LineString","coordinates":[[-99.17,19.41],[-99.16,19.42]]}}]}',
    );
    expect(ruta!.metros, 850);
    expect(ruta.puntos.first.lng, -99.17);
    expect(textoTiempo(180), '3 min');
    expect(textoDistancia(850), '850 m');
  });

  test('la hoja de ingreso del paramédico queda en el traslado', () async {
    final store = ConsultorioStore();
    store.usarDemostracion();
    const hoja = HojaIngreso(paramedico: 'Luis Ríos', ta: '120/80', glasgow: '15', hallazgos: 'Dolor abdominal', impresion: 'Abdomen agudo');
    final ok = await store.guardarHojaIngreso('t-1', hoja);
    expect(ok, isTrue);
    expect(store.traslados.single.hoja.ta, '120/80');
    expect(store.traslados.single.hoja.signos, contains('Glasgow 15'));
    expect(store.traslados.single.bitacora.where((linea) => esLineaHoja(linea.texto)), hasLength(1));
    final otra = await store.guardarHojaIngreso('t-1', const HojaIngreso(paramedico: 'Luis Ríos', ta: '110/70', glasgow: '15'));
    expect(otra, isTrue);
    expect(store.traslados.single.hoja.ta, '110/70');
    expect(store.traslados.single.bitacora.where((linea) => esLineaHoja(linea.texto)), hasLength(1));
    final leida = TrasladoCampo.fromJson({
      'id': 't-2',
      'pacienteId': 'p-ana',
      'motivo': 'Traslado',
      'estatus': 'en_camino',
      'bitacora': [
        {'cuando': '2026-11-30T22:00', 'texto': store.traslados.single.bitacora.last.texto},
      ],
    });
    expect(leida.hoja.glasgow, '15');
    expect(leida.hoja.ta, '110/70');
    store.dispose();
  });

  test('la ruta de la ambulancia apunta al paciente', () {
    final url = rutaHasta(destino: '19.4194,-99.1626', origen: 'Consultorio Roma, Ciudad de México');
    expect(url, contains('google.com/maps/dir'));
    expect(url, contains('19.4194'));
    expect(url, contains('Consultorio'));
    expect(rutaHasta(destino: '  '), isEmpty);
  });

  test('producción usa el contrato 651 de MEDINEEC', () {
    expect(ApiConfig.porPlataforma(), 'https://api.centraldeoperaciones.com/');
    expect(contratoProduccion, 'UMO220706N63|305|651');
    expect(esDireccionLocal('172.16.21.170'), isTrue);
    expect(esDireccionLocal('api.centraldeoperaciones.com'), isFalse);
  });
}

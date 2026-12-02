import 'models/agenda_libre.dart';
import 'models/consultorio.dart';

class DatosPrueba {
  static DateTime hora(int dias, int hora, int minuto) {
    final hoy = DateTime.now();
    return DateTime(hoy.year, hoy.month, hoy.day + dias, hora, minuto);
  }

  static List<Paciente> pacientes() {
    return const [
      Paciente(
        id: 'p-ana',
        nombre: 'Ana',
        apellido: 'Ríos',
        segundoApellido: 'Luna',
        alias: 'Ana',
        curp: 'RILA900101MDFRNN01',
        telefono: '5551002001',
        correo: 'ana.rios@ejemplo.local',
        sexo: 'Femenino',
        fechaNacimiento: '1990-01-01',
        tipoSangre: 'O+',
        direccion: 'Roma Norte, Ciudad de México',
        ocupacion: 'Diseñadora',
        alergias: ['Penicilina'],
        seguros: [SeguroPaciente(aseguradora: 'INDEP', afiliado: 'DH-1001', certificado: 'PX-1001', vigenciaHasta: '2027-12-31')],
        contactos: [ContactoEmergencia(nombre: 'Luis Ríos', parentesco: 'Hermano', telefono: '5551002002')],
        regionIndep: 'Centro',
      ),
      Paciente(
        id: 'p-bruno',
        nombre: 'Bruno',
        apellido: 'Salas',
        segundoApellido: 'Vega',
        alias: '',
        curp: 'SAVB850512HDFLLR02',
        telefono: '5551003003',
        correo: 'bruno.salas@ejemplo.local',
        sexo: 'Masculino',
        fechaNacimiento: '1985-05-12',
        tipoSangre: 'A+',
        direccion: 'Guadalajara, Jalisco',
        ocupacion: 'Contador',
        alergias: ['Mariscos'],
        seguros: [SeguroPaciente(aseguradora: 'INDEP', afiliado: 'DH-1002', certificado: 'PX-1002', vigenciaHasta: '2027-06-30')],
        contactos: [ContactoEmergencia(nombre: 'Marta Vega', parentesco: 'Esposa', telefono: '5551003004')],
        regionIndep: 'Occidente',
      ),
      Paciente(
        id: 'p-clara',
        nombre: 'Clara',
        apellido: 'Nieto',
        segundoApellido: 'Paz',
        alias: '',
        curp: 'NIPC780908MDFZLR03',
        telefono: '5551004005',
        correo: 'clara.nieto@ejemplo.local',
        sexo: 'Femenino',
        fechaNacimiento: '1978-09-08',
        tipoSangre: 'B+',
        direccion: 'Monterrey, Nuevo León',
        ocupacion: 'Docente',
        alergias: [],
        seguros: [SeguroPaciente(aseguradora: 'INDEP', afiliado: 'DH-1003', certificado: 'PX-1003', vigenciaHasta: '2027-03-31')],
        contactos: [],
        regionIndep: 'Norte',
      ),
      Paciente(
        id: 'p-dora',
        nombre: 'Dora',
        apellido: 'León',
        segundoApellido: '',
        alias: '',
        curp: 'LEOD850101MDFRNN04',
        telefono: '5551005006',
        correo: 'dora.leon@ejemplo.local',
        sexo: 'Femenino',
        fechaNacimiento: '1985-01-01',
        tipoSangre: 'O+',
        direccion: 'Puebla',
        ocupacion: '',
        alergias: [],
        seguros: [],
        contactos: [ContactoEmergencia(nombre: 'Luis León', parentesco: 'Hermano', telefono: '5551005007')],
        regionIndep: 'Centro',
      ),
    ];
  }

  static List<Cita> citas() {
    return [
      Cita(
        id: 'c-1',
        pacienteId: 'p-ana',
        clinica: 'Consultorio Roma',
        inicio: hora(0, 9, 0),
        fin: hora(0, 9, 30),
        estado: 'confirmada',
        motivo: 'Control de presión',
        notas: 'Trae estudios de la semana pasada.',
        videollamada: true,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1001',
        tipoServicio: 'Médico general',
        medicoId: 'm-1',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-2',
        pacienteId: 'p-bruno',
        clinica: 'Consultorio Roma',
        inicio: hora(0, 11, 30),
        fin: hora(0, 12, 0),
        estado: 'en_consulta',
        motivo: 'Dolor lumbar',
        notas: '',
        videollamada: false,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1002',
        tipoServicio: 'Médico especialista',
        medicoId: 'm-3',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-3',
        pacienteId: 'p-clara',
        clinica: 'Hospital del Valle',
        inicio: hora(0, 16, 0),
        fin: hora(0, 16, 30),
        estado: 'no_confirmada',
        motivo: 'Primera valoración',
        notas: '',
        videollamada: true,
        videollamadaUrl: '',
        pacienteNuevo: true,
        folio: 'C-1003',
        tipoServicio: 'Médico general',
        medicoId: 'm-1',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-4',
        pacienteId: 'p-ana',
        clinica: 'Consultorio Roma',
        inicio: hora(0, 13, 0),
        fin: hora(0, 13, 20),
        estado: 'terminada',
        motivo: 'Resultados de laboratorio',
        notas: 'Se explicaron los resultados.',
        videollamada: false,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1004',
        tipoServicio: 'Médico general',
        medicoId: 'm-1',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-5',
        pacienteId: 'p-bruno',
        clinica: 'Hospital del Valle',
        inicio: hora(1, 10, 0),
        fin: hora(1, 10, 30),
        estado: 'confirmada',
        motivo: 'Seguimiento',
        notas: '',
        videollamada: false,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1005',
        tipoServicio: 'Médico especialista',
        medicoId: 'm-3',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-6',
        pacienteId: 'p-clara',
        clinica: '',
        inicio: null,
        fin: null,
        estado: 'no_confirmada',
        motivo: 'Teleconsulta CAT',
        notas: 'Llamada registrada sin sede ni horario.',
        videollamada: true,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'CAT-1006',
        tipoServicio: 'Médico general',
        medicoId: '',
        origen: 'llamada',
        creadoPor: 'CAT',
      ),
      Cita(
        id: 'c-7',
        pacienteId: 'p-ana',
        clinica: 'Hospital del Valle',
        inicio: hora(2, 9, 30),
        fin: hora(2, 10, 0),
        estado: 'confirmada',
        motivo: 'Espirometría de control',
        notas: '',
        videollamada: true,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1007',
        tipoServicio: 'Gabinete',
        medicoId: 'm-2',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
      Cita(
        id: 'c-ina',
        pacienteId: 'p-dora',
        clinica: 'Consultorio Roma',
        inicio: hora(-1, 9, 0),
        fin: hora(-1, 9, 30),
        estado: 'inasistencia',
        motivo: 'Control que no se presentó',
        notas: '',
        videollamada: false,
        videollamadaUrl: '',
        pacienteNuevo: false,
        folio: 'C-1008',
        tipoServicio: 'Médico general',
        medicoId: 'm-1',
        origen: 'agenda',
        creadoPor: 'Personal de apoyo',
      ),
    ];
  }

  static List<ReferenciaCampo> referencias() {
    return const [
      ReferenciaCampo(
        id: 'rf-1',
        folio: 'RF-1001',
        tipo: 'referencia',
        pacienteId: 'p-ana',
        especialidadDestino: 'Cardiología',
        motivo: 'Soplo a valoración',
        resumenClinico: 'Control de hipertensión. Se escucha soplo.',
        estatus: 'solicitada',
        medicoSolicitaId: 'm-1',
        hospitalDestinoId: 'h-valle',
        urgencia: 'ordinaria',
      ),
    ];
  }

  static List<HospitalRed> hospitales() {
    return const [
      HospitalRed(
        id: 'h-roma',
        nombre: 'Consultorio Roma',
        ciudad: 'Ciudad de México',
        nivel: 'Consulta externa',
        camas: 0,
        quirofanos: 0,
        especialidades: ['medicina_general', 'cardiologia'],
        convenio: true,
        tipo: 'sucursal',
        telefono: '5552001001',
        correo: 'roma@ejemplo.local',
        direccion: 'Av. Álvaro Obregón 100',
        estatus: 'Activo',
        latitud: 19.4162,
        longitud: -99.1718,
      ),
      HospitalRed(
        id: 'h-valle',
        nombre: 'Hospital del Valle',
        ciudad: 'Monterrey',
        nivel: 'Segundo nivel',
        camas: 80,
        quirofanos: 4,
        especialidades: ['traumatologia', 'medicina_general'],
        convenio: true,
        tipo: 'matriz',
        telefono: '5552001002',
        correo: 'valle@ejemplo.local',
        direccion: 'Av. Constitución 250',
        estatus: 'Activo',
      ),
      HospitalRed(
        id: 'h-segura',
        nombre: 'Aseguradora Ejemplo',
        ciudad: 'Guadalajara',
        nivel: 'Convenio',
        camas: null,
        quirofanos: null,
        especialidades: ['medicina_general'],
        convenio: true,
        tipo: 'aseguradora',
        telefono: '5552001003',
        correo: 'convenio@ejemplo.local',
        direccion: 'Av. Americas 40',
        estatus: 'Activo',
      ),
    ];
  }

  static List<Medico> medicos() {
    return const [
      Medico(
        id: 'm-1',
        nombre: 'Elena',
        apellido: 'Cruz',
        segundoApellido: 'Sol',
        cedula: '1234567',
        especialidad: 'Medicina general',
        esEspecialista: false,
        telefono: '5553001001',
        correo: 'elena.cruz@ejemplo.local',
        estatus: 'Activo',
        hospitales: ['h-roma', 'h-valle'],
      ),
      Medico(
        id: 'm-2',
        nombre: 'Iván',
        apellido: 'Mora',
        segundoApellido: 'León',
        cedula: '7654321',
        especialidad: 'Cardiología',
        esEspecialista: true,
        telefono: '5553001002',
        correo: 'ivan.mora@ejemplo.local',
        estatus: 'Activo',
        hospitales: ['h-roma'],
      ),
      Medico(
        id: 'm-3',
        nombre: 'Rosa',
        apellido: 'Pineda',
        segundoApellido: 'Gil',
        cedula: '2468101',
        especialidad: 'Traumatología',
        esEspecialista: true,
        telefono: '5553001003',
        correo: 'rosa.pineda@ejemplo.local',
        estatus: 'Activo',
        hospitales: ['h-valle'],
      ),
    ];
  }

  static List<Mensaje> mensajes() {
    return [
      Mensaje(id: 'msg-1', pacienteId: 'p-ana', texto: '¿Puedo llegar diez minutos tarde?', de: 'paciente', cuando: hora(0, 8, 10)),
      Mensaje(id: 'msg-2', pacienteId: 'p-clara', texto: 'Confirmo la cita de las 16:00.', de: 'paciente', cuando: hora(0, 7, 40)),
    ];
  }

  static List<ExpedienteClinico> expedientes() {
    return const [
      ExpedienteClinico(
        pacienteId: 'p-ana',
        antecedentes: [
          Antecedente(titulo: 'Personales patológicos', detalle: 'Hipertensión arterial desde 2022, en tratamiento.'),
          Antecedente(titulo: 'Alergias', detalle: 'Penicilina. Reacción cutánea.'),
        ],
        archivos: [ArchivoExpediente(nombre: 'quimica-ana.pdf', fecha: '2026-10-20')],
        consentimientos: [ConsentimientoRegistro(nombre: 'Consentimiento general del derechohabiente', fecha: '2026-10-01', firmado: true)],
      ),
      ExpedienteClinico(
        pacienteId: 'p-bruno',
        antecedentes: [Antecedente(titulo: 'Personales patológicos', detalle: 'Lumbalgia recurrente. Sin cirugías.')],
        archivos: [],
        consentimientos: [ConsentimientoRegistro(nombre: 'Consentimiento general del derechohabiente', fecha: '2026-09-12', firmado: true)],
      ),
    ];
  }

  static List<ConsultaClinica> consultas() {
    return [
      ConsultaClinica(
        id: 'k-ana',
        citaId: 'c-4',
        pacienteId: 'p-ana',
        medicoId: 'm-1',
        motivo: 'Resultados de laboratorio',
        diagnostico: 'Hipertensión arterial en control',
        plan: 'Continuar losartán y repetir la química en tres meses.',
        notaClinica: 'Presión 128/82. Sin datos de alarma. Se revisaron los estudios previos.',
        folio: 'K-1004',
        folioReceta: 'RX-2401',
        medicamentos: const [
          MedicamentoLinea(
            nombre: 'Losartán',
            detalle: '50 mg · tableta · 1 cada 24 h · oral · 30 días',
            indicacion: 'Por la mañana',
          ),
          MedicamentoLinea(
            nombre: 'Ácido acetilsalicílico',
            detalle: '100 mg · tableta · 1 cada 24 h · oral',
            estatusEntrega: 'surtido',
            evidenciaNombre: 'entrega-ana.pdf',
            fechaEntrega: '2026-10-21T11:00:00',
          ),
        ],
        ordenes: const [
          OrdenEstudio(
            id: 'o-ana-lab',
            tipo: 'Laboratorio',
            concepto: 'Química sanguínea',
            indicacion: 'En ayuno',
            lugar: 'Laboratorio Roma',
            folio: 'LB-2026-014',
            estatus: 'en_proceso',
          ),
          OrdenEstudio(
            id: 'o-ana-gab',
            tipo: 'Gabinete',
            concepto: 'Electrocardiograma',
            lugar: 'Gabinete Roma',
            folio: 'GB-2026-008',
          ),
        ],
      ),
      ConsultaClinica(
        id: 'k-bruno',
        citaId: 'c-2',
        pacienteId: 'p-bruno',
        medicoId: 'm-3',
        motivo: 'Dolor lumbar',
        diagnostico: 'Lumbalgia mecánica',
        plan: 'Analgesia y radiografía si no cede en una semana.',
        notaClinica: 'Dolor al movimiento, sin déficit neurológico.',
        folio: 'K-1002',
        folioReceta: 'RX-2402',
        medicamentos: const [
          MedicamentoLinea(
            nombre: 'Ibuprofeno',
            detalle: '400 mg · tableta · 1 cada 8 h · oral · 5 días',
            indicacion: 'Con alimentos',
          ),
        ],
        ordenes: const [
          OrdenEstudio(
            id: 'o-bruno-gab',
            tipo: 'Gabinete',
            concepto: 'Radiografía lumbar',
            indicacion: 'Dos proyecciones',
            lugar: 'Gabinete del Valle',
            folio: 'GB-2026-011',
          ),
        ],
      ),
    ];
  }

  static List<TrasladoCampo> traslados() {
    return const [
      TrasladoCampo(
        id: 't-1',
        folio: 'TR-1001',
        pacienteId: 'p-ana',
        motivo: 'Valoración en urgencias',
        estatus: 'solicitado',
        direccion: 'Roma Norte, Ciudad de México',
        hospitalAmbulanciaId: 'h-roma',
        referencia: 'Frente al parque Río de Janeiro',
        telefonoContacto: '5551002001',
        latitud: 19.4194,
        longitud: -99.1626,
      ),
    ];
  }

  static List<CirugiaCampo> cirugias() {
    return const [
      CirugiaCampo(
        id: 'cx-1',
        folio: 'CX-1001',
        pacienteId: 'p-bruno',
        concepto: 'Artroscopía de rodilla',
        estatus: 'programada',
        fechaProgramada: '2026-11-26T08:00',
        hospitalId: 'h-valle',
      ),
    ];
  }

  static List<AgendaMedico> agendas() {
    const dias = [1, 2, 3, 4, 5];
    return [
      for (final dia in dias) ...[
        AgendaMedico(id: 'ag-m1-roma-$dia', medicoId: 'm-1', hospitalId: 'h-roma', dia: dia, inicio: '09:00', fin: '14:00', duracionMin: 30),
        AgendaMedico(id: 'ag-m1-valle-$dia', medicoId: 'm-1', hospitalId: 'h-valle', dia: dia, inicio: '15:00', fin: '18:00', duracionMin: 30),
        AgendaMedico(id: 'ag-m2-roma-$dia', medicoId: 'm-2', hospitalId: 'h-roma', dia: dia, inicio: '09:00', fin: '13:00', duracionMin: 30),
        AgendaMedico(id: 'ag-m3-valle-$dia', medicoId: 'm-3', hospitalId: 'h-valle', dia: dia, inicio: '10:00', fin: '14:00', duracionMin: 30),
      ],
    ];
  }

  static List<CuponBeneficio> cupones() {
    return const [
      CuponBeneficio(id: 'b-1', codigo: 'LAB10', descripcion: '10% en estudios de laboratorio de la red', porcentaje: '10', activo: true),
      CuponBeneficio(id: 'b-2', codigo: 'FARMA', descripcion: 'Descuento en farmacia de convenio', porcentaje: '15', activo: true),
    ];
  }

  static Map<String, String> especialidades() {
    return const {
      'medicina_general': 'Medicina general',
      'cardiologia': 'Cardiología',
      'traumatologia': 'Traumatología',
    };
  }
}

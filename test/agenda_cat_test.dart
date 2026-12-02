import 'package:flutter_test/flutter_test.dart';
import 'package:sisco_hospitales_mobile/services/roles.dart';
import 'package:sisco_hospitales_mobile/services/sesion.dart';
import 'package:sisco_hospitales_mobile/state/consultorio_store.dart';

void main() {
  test('el call center aparta un hueco libre y la reserva deja la cita sin confirmar', () async {
    final store = ConsultorioStore()..usarDemostracion();
    final hoy = DateTime.now();
    final nueve = DateTime(hoy.year, hoy.month, hoy.day, 9);
    expect(store.huecosDe('m-1', 'h-roma').any((hueco) => hueco.inicio == nueve), isFalse);
    expect(store.huecosDe('m-1', 'h-roma'), isNotEmpty);
    expect(store.cupones, hasLength(2));
    expect(store.beneficiosActivo, isTrue);
    expect(store.consultoriosAgenda.any((sede) => sede.tipo == 'aseguradora'), isFalse);

    final hueco = store.huecosDe('m-1', 'h-roma').first;
    final agenda = await store.agendarDesdeCat(
      pacienteId: 'p-ana',
      hospitalId: 'h-roma',
      medicoId: 'm-1',
      inicio: hueco.inicio,
      fin: hueco.fin,
      servicio: 'Médico general',
      motivo: 'Control',
      teleconsulta: true,
    );
    expect(agenda.ok, isTrue);
    expect(store.citas.any((cita) => cita.pacienteId == 'p-ana' && cita.inicio == hueco.inicio && cita.estado == 'confirmada' && cita.videollamada), isTrue);
    expect(store.agendadasHoyPorCat(), isNotEmpty);

    final libre = store.huecosDe('m-2', 'h-roma').first;
    final reserva = await store.reservarHueco(
      nombre: 'Luis Pérez',
      telefono: '5551112233',
      hospitalId: 'h-roma',
      medicoId: 'm-2',
      inicio: libre.inicio,
      fin: libre.fin,
    );
    expect(reserva.ok, isTrue);
    final nuevo = store.pacientes.last;
    expect(nuevo.nombre, 'Luis');
    expect(nuevo.telefono, '5551112233');
    expect(store.citas.any((cita) => cita.pacienteId == nuevo.id && cita.estado == 'no_confirmada'), isTrue);
  });

  test('el rol de call center abre la llamada y las ambulancias', () {
    final claves = clavesDeRoles(const [RolSisco(id: null, nombre: 'Call Center SaludOMG')], const []);
    final modulos = modulosDe(claves, pacienteLigado: false, medicoLigado: false);
    expect(modulos, containsAll(['callcenter', 'ambulancias']));
  });
}

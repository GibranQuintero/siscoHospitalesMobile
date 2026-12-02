import '../formato.dart';
import 'sesion.dart';

class EquivalenciaRol {
  const EquivalenciaRol({required this.nombre, required this.clave, this.id});

  final String nombre;
  final String clave;
  final int? id;

  factory EquivalenciaRol.fromJson(Map<String, dynamic> json) {
    final crudo = json['idRolSisco'];
    return EquivalenciaRol(
      nombre: cadena(json['nombreRolSisco']),
      clave: cadena(json['claveRol']),
      id: crudo is num ? crudo.toInt() : int.tryParse(cadena(crudo)),
    );
  }
}

/// Las mismas equivalencias de la web, por si el contrato todavía no las trae.
const equivalenciasBase = <EquivalenciaRol>[
  EquivalenciaRol(nombre: 'Administrador SaludOMG', clave: 'administrador'),
  EquivalenciaRol(nombre: 'Profesional de la Salud SaludOMG', clave: 'doctora'),
  EquivalenciaRol(nombre: 'Personal de Apoyo SaludOMG', clave: 'asistente'),
  EquivalenciaRol(nombre: 'Paciente SaludOMG', clave: 'paciente'),
  EquivalenciaRol(nombre: 'Laboratorio SaludOMG', clave: 'laboratorio'),
  EquivalenciaRol(nombre: 'Farmacia SaludOMG', clave: 'farmacia'),
  EquivalenciaRol(nombre: 'Call Center SaludOMG', clave: 'cat'),
  EquivalenciaRol(nombre: 'Medico CAT SaludOMG', clave: 'cat'),
  EquivalenciaRol(nombre: 'Médico CAT SaludOMG', clave: 'cat'),
  EquivalenciaRol(nombre: 'Coordinador', clave: 'cat'),
  EquivalenciaRol(nombre: 'Coordinador SaludOMG', clave: 'cat'),
  EquivalenciaRol(nombre: 'Cirugias SaludOMG', clave: 'cirugia'),
  EquivalenciaRol(nombre: 'Cirujano SaludOMG', clave: 'cirujano'),
  EquivalenciaRol(nombre: 'Administrador Hospitales SaludOMG', clave: 'adm_hospital'),
  EquivalenciaRol(nombre: 'Administrador Gabinete SaludOMG', clave: 'adm_gabinete'),
  EquivalenciaRol(nombre: 'Administrador Farmacias SaludOMG', clave: 'adm_farmacia'),
];

const ordenModulos = ['paciente', 'doctor', 'farmacia', 'laboratorio', 'recepcion', 'callcenter', 'admin', 'ambulancias', 'cirugia'];

Set<String> clavesDeRoles(List<RolSisco> roles, List<EquivalenciaRol> extra) {
  final todas = [...equivalenciasBase, ...extra];
  final porNombre = <String, EquivalenciaRol>{
    for (final item in todas)
      if (limpio(item.nombre).isNotEmpty) limpio(item.nombre): item,
  };
  final claves = <String>{};
  for (final rol in roles) {
    EquivalenciaRol? hallada;
    if (rol.id != null) {
      for (final item in todas) {
        if (item.id != null && item.id == rol.id) hallada = item;
      }
    }
    hallada ??= porNombre[limpio(rol.nombre)];
    if (hallada != null && hallada.clave.isNotEmpty) {
      claves.add(hallada.clave);
      continue;
    }
    _clavesPorTexto(limpio(rol.nombre), claves);
  }
  return claves;
}

void _clavesPorTexto(String texto, Set<String> claves) {
  if (texto.isEmpty) return;
  final admin = texto.contains('administrador') || texto.contains('administracion');
  if (admin && texto.contains('gabinete')) {
    claves.add('adm_gabinete');
  } else if (admin && texto.contains('farmac')) {
    claves.add('adm_farmacia');
  } else if (admin && texto.contains('hospital')) {
    claves.add('adm_hospital');
  } else if (admin) {
    claves.add('administrador');
  }
  if (texto.contains('farmac') && !admin) claves.add('farmacia');
  if (texto.contains('laboratorio')) claves.add('laboratorio');
  if (texto.contains('cirujan')) claves.add('cirujano');
  if (texto.contains('cirugia')) claves.add('cirugia');
  if (texto.contains('profesional') || texto.contains('doctor') || (texto.contains('medico') && !texto.contains('medico cat'))) {
    claves.add('doctora');
  }
  if (texto.contains('apoyo') || texto.contains('recepcion') || texto.contains('asistente')) claves.add('asistente');
  if (texto.contains('paciente') || texto.contains('derechohabiente')) claves.add('paciente');
  if (texto.contains('medico cat') || texto.contains('coordinador') || texto.contains('call center') || texto.contains('ambulancia')) {
    claves.add('cat');
  }
}

/// Cada rol abre solo su módulo. El administrador opera los de personal; el derechohabiente, el suyo.
List<String> modulosDe(Set<String> claves, {required bool pacienteLigado, required bool medicoLigado}) {
  final salida = <String>{};
  if (claves.contains('administrador')) {
    salida.addAll(['paciente', 'doctor', 'farmacia', 'laboratorio', 'recepcion', 'callcenter', 'admin', 'ambulancias', 'cirugia']);
  }
  if (claves.contains('doctora') || medicoLigado) salida.add('doctor');
  if (claves.contains('farmacia') || claves.contains('adm_farmacia')) salida.add('farmacia');
  if (claves.contains('laboratorio') || claves.contains('adm_gabinete')) salida.add('laboratorio');
  if (claves.contains('asistente')) {
    salida.add('recepcion');
    salida.add('callcenter');
  }
  if (claves.contains('adm_hospital')) salida.add('admin');
  if (claves.contains('cat')) {
    salida.add('ambulancias');
    salida.add('callcenter');
  }
  if (claves.contains('cirugia') || claves.contains('cirujano')) salida.add('cirugia');
  if (claves.contains('paciente') || pacienteLigado) salida.add('paciente');
  return [for (final modulo in ordenModulos) if (salida.contains(modulo)) modulo];
}

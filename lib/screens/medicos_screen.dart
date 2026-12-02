import 'package:flutter/material.dart';

import '../enlaces.dart';
import '../formato.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';
import '../widgets/comun.dart';

class MedicosScreen extends StatefulWidget {
  const MedicosScreen({super.key});

  @override
  State<MedicosScreen> createState() => _MedicosScreenState();
}

class _MedicosScreenState extends State<MedicosScreen> {
  final _busqueda = TextEditingController();

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final consulta = limpio(_busqueda.text.trim());
    final muchos = store.medicos.length > 24;
    final medicos = store.medicos.where((medico) {
      if (consulta.isEmpty) return !muchos;
      return limpio('${medico.nombreCompleto} ${medico.cedula} ${medico.especialidad} ${medico.correo}').contains(consulta);
    }).take(40).toList();

    return RefreshIndicator(
      color: azul,
      onRefresh: store.cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text('Médicos', style: TextStyle(color: marino, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${store.medicos.length} en la red', style: const TextStyle(color: suave)),
          const SizedBox(height: 12),
          TextField(
            controller: _busqueda,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Buscar médico, cédula o especialidad', prefixIcon: Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          if (medicos.isEmpty)
            AvisoVacio(texto: consulta.isEmpty && muchos ? 'Hay ${store.medicos.length} médicos. Escribe el nombre o la cédula.' : 'No hay médicos con ese criterio.')
          else
            for (final medico in medicos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: tarjeta(),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AvatarIniciales(iniciales: inicialesDe(medico.nombre, medico.apellido), gradiente: gradienteDoctor, tamano: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(medico.nombreCompleto, style: const TextStyle(color: texto, fontSize: 16, fontWeight: FontWeight.w800))),
                                if (medico.estatus.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: exito.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                                    child: Text(medico.estatus, style: const TextStyle(color: exito, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                              ],
                            ),
                            if (medico.cedula.isNotEmpty) Text('Cédula ${medico.cedula}', style: const TextStyle(color: suave, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(
                              medico.esEspecialista && medico.especialidad.isNotEmpty ? medico.especialidad : 'Médico general',
                              style: const TextStyle(color: azul, fontWeight: FontWeight.w700),
                            ),
                            if (medico.telefono.isNotEmpty)
                              TextButton.icon(
                                onPressed: () => abrirSiPuede(context, enlaceTelefono(medico.telefono)),
                                icon: const Icon(Icons.call_outlined, size: 18),
                                label: Text(medico.telefono),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../formato.dart';
import '../models/consultorio.dart';
import '../state/consultorio_store.dart';
import '../theme/sisco_theme.dart';

/// Póliza del derechohabiente y beneficios del contrato. Solo se leen.
class PolizaLectura extends StatelessWidget {
  const PolizaLectura({super.key, required this.paciente});

  final Paciente paciente;

  @override
  Widget build(BuildContext context) {
    final store = ConsultorioScope.of(context);
    final activos = store.cupones.where((cupon) => cupon.activo).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: tarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('PÓLIZA', style: TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          if (paciente.seguros.isEmpty)
            const Text('Sin póliza registrada en la ficha.', style: TextStyle(color: gris, height: 1.3))
          else
            for (final seguro in paciente.seguros) ...[
              Text(seguro.aseguradora.isEmpty ? 'Póliza' : seguro.aseguradora, style: const TextStyle(color: texto, fontWeight: FontWeight.w800)),
              Text(
                [
                  if (seguro.afiliado.isNotEmpty) 'Afiliación ${seguro.afiliado}',
                  if (seguro.certificado.isNotEmpty) 'Póliza ${seguro.certificado}',
                  if (seguro.vigenciaHasta.isNotEmpty) 'Vigente hasta ${fechaDia(seguro.vigenciaHasta)}',
                ].join(' · '),
                style: const TextStyle(color: gris, height: 1.3),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 4),
          const Text('BENEFICIOS', style: TextStyle(color: suave, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
          const SizedBox(height: 6),
          if (!store.beneficiosActivo)
            const Text('Los beneficios de este contrato todavía no están activos.', style: TextStyle(color: gris, height: 1.3))
          else if (activos.isEmpty)
            const Text('Este contrato no tiene beneficios cargados.', style: TextStyle(color: gris, height: 1.3))
          else
            for (final cupon in activos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${cupon.codigo.isEmpty ? 'Beneficio' : cupon.codigo}${cupon.porcentaje.isEmpty ? '' : ' · ${cupon.porcentaje}%'}  ${cupon.descripcion}',
                  style: const TextStyle(color: texto, height: 1.3),
                ),
              ),
        ],
      ),
    );
  }
}

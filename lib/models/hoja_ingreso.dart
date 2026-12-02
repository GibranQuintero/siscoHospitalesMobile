import 'dart:convert';

/// Marca de la bitácora donde viaja la hoja. El servidor ya guarda esa bitácora.
const marcaHojaIngreso = 'HOJA-INGRESO ';

class HojaIngreso {
  const HojaIngreso({
    this.paramedico = '',
    this.conciencia = '',
    this.ta = '',
    this.fc = '',
    this.fr = '',
    this.temperatura = '',
    this.spo2 = '',
    this.glucosa = '',
    this.glasgow = '',
    this.alergias = '',
    this.medicamentos = '',
    this.procedimientos = '',
    this.hallazgos = '',
    this.impresion = '',
  });

  final String paramedico;
  final String conciencia;
  final String ta;
  final String fc;
  final String fr;
  final String temperatura;
  final String spo2;
  final String glucosa;
  final String glasgow;
  final String alergias;
  final String medicamentos;
  final String procedimientos;
  final String hallazgos;
  final String impresion;

  bool get tieneDatos => [
        paramedico,
        conciencia,
        ta,
        fc,
        fr,
        temperatura,
        spo2,
        glucosa,
        glasgow,
        alergias,
        medicamentos,
        procedimientos,
        hallazgos,
        impresion,
      ].any((texto) => texto.trim().isNotEmpty);

  String get signos {
    final partes = <String>[
      if (ta.trim().isNotEmpty) 'TA ${ta.trim()}',
      if (fc.trim().isNotEmpty) 'FC ${fc.trim()}',
      if (fr.trim().isNotEmpty) 'FR ${fr.trim()}',
      if (temperatura.trim().isNotEmpty) 'Temp. ${temperatura.trim()}',
      if (spo2.trim().isNotEmpty) 'SpO2 ${spo2.trim()}',
      if (glucosa.trim().isNotEmpty) 'Glucosa ${glucosa.trim()}',
      if (glasgow.trim().isNotEmpty) 'Glasgow ${glasgow.trim()}',
    ];
    return partes.join(' · ');
  }

  Map<String, String> toJson() => {
        'paramedico': paramedico,
        'conciencia': conciencia,
        'ta': ta,
        'fc': fc,
        'fr': fr,
        'temperatura': temperatura,
        'spo2': spo2,
        'glucosa': glucosa,
        'glasgow': glasgow,
        'alergias': alergias,
        'medicamentos': medicamentos,
        'procedimientos': procedimientos,
        'hallazgos': hallazgos,
        'impresion': impresion,
      };

  factory HojaIngreso.fromJson(Map<String, dynamic> json) {
    String leer(String clave) => json[clave] == null ? '' : '${json[clave]}';
    return HojaIngreso(
      paramedico: leer('paramedico'),
      conciencia: leer('conciencia'),
      ta: leer('ta'),
      fc: leer('fc'),
      fr: leer('fr'),
      temperatura: leer('temperatura'),
      spo2: leer('spo2'),
      glucosa: leer('glucosa'),
      glasgow: leer('glasgow'),
      alergias: leer('alergias'),
      medicamentos: leer('medicamentos'),
      procedimientos: leer('procedimientos'),
      hallazgos: leer('hallazgos'),
      impresion: leer('impresion'),
    );
  }
}

bool esLineaHoja(String texto) => texto.startsWith(marcaHojaIngreso);

HojaIngreso hojaDeTextos(Iterable<String> textos) {
  for (final texto in textos.toList().reversed) {
    if (!esLineaHoja(texto)) continue;
    try {
      final data = jsonDecode(texto.substring(marcaHojaIngreso.length));
      if (data is Map<String, dynamic>) return HojaIngreso.fromJson(data);
      if (data is Map) return HojaIngreso.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {}
  }
  return const HojaIngreso();
}

String textoHoja(HojaIngreso hoja) => marcaHojaIngreso + jsonEncode(hoja.toJson());

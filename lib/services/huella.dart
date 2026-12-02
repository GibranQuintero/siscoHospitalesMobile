import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Entrada rápida con huella o Face ID. No guarda la contraseña: solo abre la sesión que ya quedó en el teléfono.
class Huella {
  static const _clave = 'sisco_huella';
  static const _pregunta = 'sisco_huella_preguntada';
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> yaPreguntada() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_pregunta) ?? false;
  }

  static Future<void> marcarPreguntada() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pregunta, true);
  }

  static Future<bool> activa() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_clave) ?? false;
  }

  static Future<void> activar(bool valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_clave, valor);
  }

  static Future<bool> puede() async {
    try {
      return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> confirmar() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Confirma tu identidad para entrar a SISCO',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}

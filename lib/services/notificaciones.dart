import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class AvisoCita {
  const AvisoCita({required this.clave, required this.titulo, required this.cuerpo, required this.paraMedico});

  final String clave;
  final String titulo;
  final String cuerpo;
  final bool paraMedico;
}

/// Aviso del sistema cuando la web agenda una consulta para el paciente o para el médico.
class Notificaciones {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static var _lista = false;

  static Future<void> preparar() async {
    if (_lista) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
    _lista = true;
  }

  static Future<void> mostrar(AvisoCita aviso) async {
    try {
      await preparar();
      const detalles = NotificationDetails(
        android: AndroidNotificationDetails(
          'citas',
          'Citas',
          channelDescription: 'Aviso cuando se agenda una consulta',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(aviso.clave.hashCode & 0x7fffffff, aviso.titulo, aviso.cuerpo, detalles);
    } catch (_) {
      // Si el teléfono no deja mostrar el aviso del sistema, el cartel de la app sigue visible.
    }
  }
}

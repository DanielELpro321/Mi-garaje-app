/// Recordatorios diarios (mañana y tarde) para registrar lo que se le hizo a
/// la moto: tanqueadas, mantenimientos o reparaciones.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'error_log.dart';

/// Hora del día en minutos desde medianoche (480 = 8:00 a. m.).
String reminderTimeLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  final suffix = h < 12 ? 'a. m.' : 'p. m.';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} $suffix';
}

abstract final class DailyReminders {
  static const morningId = 7001;
  static const eveningId = 7002;

  static const _channel = AndroidNotificationDetails(
    'recordatorios_diarios',
    'Recordatorios diarios',
    channelDescription:
        'Te recuerda registrar tanqueadas, mantenimientos y reparaciones.',
    importance: Importance.high,
    priority: Priority.high,
  );

  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<bool>? _ready;

  static Future<bool> _init() => _ready ??= _doInit();

  @visibleForTesting
  static void debugReset() => _ready = null;

  static Future<bool> _doInit() async {
    try {
      tzdata.initializeTimeZones();
      await _setLocalTimezone();
      // En iOS devuelve `false` cuando aún no hay permiso (no pedimos nada
      // aquí); eso no es un fallo, el permiso se pide en [requestPermission].
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_moto'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      return true;
    } on MissingPluginException {
      return false; // tests o plataforma sin soporte
    } catch (e, s) {
      ErrorLog.record(e, s, context: 'recordatorios');
      return false;
    }
  }

  static Future<void> _setLocalTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
      return;
    } catch (_) {
      // Sin nombre de zona: se busca una con el mismo desfase actual.
    }
    final offset = DateTime.now().timeZoneOffset.inMilliseconds;
    const preferred = 'America/Bogota';
    final locations = tz.timeZoneDatabase.locations;
    final bogota = locations[preferred];
    if (bogota != null &&
        tz.TZDateTime.now(bogota).timeZoneOffset.inMilliseconds == offset) {
      tz.setLocalLocation(bogota);
      return;
    }
    for (final loc in locations.values) {
      if (tz.TZDateTime.now(loc).timeZoneOffset.inMilliseconds == offset) {
        tz.setLocalLocation(loc);
        return;
      }
    }
  }

  /// Pide permiso para mostrar notificaciones. Devuelve `false` si se negó.
  static Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
      return true;
    } on MissingPluginException {
      return false;
    } catch (e, s) {
      ErrorLog.record(e, s, context: 'recordatorios');
      return false;
    }
  }

  /// Próxima vez que el reloj marque [minutes] (hoy o mañana).
  @visibleForTesting
  static tz.TZDateTime nextAt(int minutes, tz.TZDateTime now) {
    var at = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }

  /// Programa (o quita) los dos recordatorios diarios.
  static Future<void> apply({
    required bool enabled,
    required int morningMinutes,
    required int eveningMinutes,
    bool askPermission = false,
  }) async {
    if (!await _init()) return;
    try {
      await _plugin.cancel(id: morningId);
      await _plugin.cancel(id: eveningId);
      if (!enabled) return;
      if (askPermission) await requestPermission();

      // Hora exacta si Android lo permite; si no, Android puede retrasarlos
      // varias horas.
      var mode = AndroidScheduleMode.inexactAllowWhileIdle;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final exact = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.canScheduleExactNotifications();
        if (exact ?? false) mode = AndroidScheduleMode.exactAllowWhileIdle;
      }

      final now = tz.TZDateTime.now(tz.local);
      const details = NotificationDetails(
        android: _channel,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
      );
      await _plugin.zonedSchedule(
        id: morningId,
        scheduledDate: nextAt(morningMinutes, now),
        notificationDetails: details,
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        title: 'Buenos días 🏍️',
        body: '¿Vas a rodar hoy? Si tanqueas o le haces algo a la moto, anótalo en Mi Garaje.',
      );
      await _plugin.zonedSchedule(
        id: eveningId,
        scheduledDate: nextAt(eveningMinutes, now),
        notificationDetails: details,
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        title: '¿Cómo le fue a la moto hoy?',
        body: '¿Le echaste gasolina, le hiciste mantenimiento o alguna reparación? Regístralo antes de que se te olvide.',
      );
    } on MissingPluginException {
      return;
    } catch (e, s) {
      ErrorLog.record(e, s, context: 'recordatorios');
    }
  }
}

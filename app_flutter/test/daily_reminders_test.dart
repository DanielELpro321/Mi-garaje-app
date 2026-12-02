import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_garaje/models/models.dart';
import 'package:mi_garaje/services/daily_reminders.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('etiqueta de hora en formato de 12 horas', () {
    expect(reminderTimeLabel(8 * 60), '8:00 a. m.');
    expect(reminderTimeLabel(18 * 60 + 5), '6:05 p. m.');
    expect(reminderTimeLabel(0), '12:00 a. m.');
    expect(reminderTimeLabel(12 * 60 + 30), '12:30 p. m.');
  });

  test('programa hoy si la hora no ha pasado y mañana si ya pasó', () {
    final bogota = tz.getLocation('America/Bogota');
    final now = tz.TZDateTime(bogota, 2026, 12, 2, 14, 30);

    final evening = DailyReminders.nextAt(18 * 60, now);
    expect(evening, tz.TZDateTime(bogota, 2026, 12, 2, 18));

    final morning = DailyReminders.nextAt(8 * 60, now);
    expect(morning, tz.TZDateTime(bogota, 2026, 12, 3, 8));

    // Justo a la hora exacta pasa al día siguiente.
    final exact = DailyReminders.nextAt(14 * 60 + 30, now);
    expect(exact, tz.TZDateTime(bogota, 2026, 12, 3, 14, 30));
  });

  test('cruza fin de mes y de año', () {
    final bogota = tz.getLocation('America/Bogota');
    final now = tz.TZDateTime(bogota, 2026, 12, 31, 20);
    expect(
      DailyReminders.nextAt(8 * 60, now),
      tz.TZDateTime(bogota, 2027, 1, 1, 8),
    );
  });

  group('iPhone', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final calls = <String>[];

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      DailyReminders.debugReset();
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            return switch (call.method) {
              // iOS responde `false` al inicializar si aún no hay permiso.
              'initialize' => false,
              'requestPermissions' => true,
              _ => null,
            };
          });
    });

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
      'pide el permiso aunque initialize devuelva false (regresión)',
      () async {
        expect(await DailyReminders.requestPermission(), isTrue);
        expect(calls, containsAllInOrder(['initialize', 'requestPermissions']));
      },
    );

    test('programa los dos recordatorios', () async {
      await DailyReminders.apply(
        enabled: true,
        morningMinutes: 8 * 60,
        eveningMinutes: 18 * 60,
        askPermission: true,
      );
      expect(calls, contains('requestPermissions'));
      expect(calls.where((m) => m == 'zonedSchedule'), hasLength(2));
    });
  });

  test(
    'la configuración viaja en el respaldo y datos viejos quedan activos',
    () {
      final data = GarageData()
        ..dailyReminders = false
        ..morningReminder = 7 * 60 + 15
        ..eveningReminder = 19 * 60;
      final copy = GarageData.fromJson(data.toJson());
      expect(copy.dailyReminders, isFalse);
      expect(copy.morningReminder, 7 * 60 + 15);
      expect(copy.eveningReminder, 19 * 60);

      final legacy = GarageData.fromJson({'schemaVersion': 2});
      expect(legacy.dailyReminders, isTrue);
      expect(legacy.morningReminder, 8 * 60);
      expect(legacy.eveningReminder, 18 * 60);

      final broken = GarageData.fromJson({'morningReminder': 5000});
      expect(broken.morningReminder, 8 * 60);
    },
  );
}

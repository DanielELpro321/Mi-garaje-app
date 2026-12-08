import 'entries.dart';
import 'vehicle.dart';
import 'vehicle_document.dart';

class GarageData {
  GarageData();

  /// Versión del formato guardado. Súbela si cambia la estructura y agrega
  /// la migración en [GarageData.fromJson].
  static const currentSchemaVersion = 2;
  static const defaultPricePerGallon = 16350.0;

  List<Vehicle> vehicles = [];
  List<FuelEntry> fuel = [];
  List<ServiceEntry> services = [];
  List<VehicleDocument> documents = [];
  List<ExpenseEntry> expenses = [];
  String owner = '';
  String nickname = '';
  String city = '';
  String? avatarPath;
  double pricePerGallon = defaultPricePerGallon;

  /// Se conserva para compatibilidad con datos anteriores; ya no se muestra.
  bool notifications = true;

  /// Muestra avisos de vencimientos en Inicio.
  bool reminders = true;

  /// Notificación diaria (mañana y tarde) para registrar lo que se le hizo
  /// a la moto. Las horas van en minutos desde medianoche.
  static const defaultMorningReminder = 8 * 60;
  static const defaultEveningReminder = 18 * 60;
  bool dailyReminders = true;

  /// Apariencia: `system` (automático), `light` o `dark`.
  String themeMode = 'system';
  int morningReminder = defaultMorningReminder;
  int eveningReminder = defaultEveningReminder;

  /// Todas las rutas de imagen guardadas (moto, documentos y avatar).
  Iterable<String> get imagePaths sync* {
    for (final v in vehicles) {
      if (v.imagePath != null) yield v.imagePath!;
    }
    for (final d in documents) {
      if (d.imagePath != null) yield d.imagePath!;
    }
    if (avatarPath != null) yield avatarPath!;
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': currentSchemaVersion,
    'vehicles': vehicles.map((e) => e.toJson()).toList(),
    'fuel': fuel.map((e) => e.toJson()).toList(),
    'services': services.map((e) => e.toJson()).toList(),
    'documents': documents.map((e) => e.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'owner': owner,
    'nickname': nickname,
    'city': city,
    'avatarPath': avatarPath,
    'pricePerGallon': pricePerGallon,
    'notifications': notifications,
    'reminders': reminders,
    'dailyReminders': dailyReminders,
    'themeMode': themeMode,
    'morningReminder': morningReminder,
    'eveningReminder': eveningReminder,
  };

  static int _minutes(Object? raw, int fallback) {
    final value = (raw as num?)?.toInt();
    return value == null || value < 0 || value >= 24 * 60 ? fallback : value;
  }

  static List<T> _list<T>(
    Object? raw,
    T Function(Map<String, dynamic>) parse,
  ) => (raw as List? ?? [])
      .whereType<Map>()
      .map((e) => parse(Map<String, dynamic>.from(e)))
      .toList();

  factory GarageData.fromJson(Map<String, dynamic> json) => GarageData()
    ..vehicles = _list(json['vehicles'], Vehicle.fromJson)
    ..fuel = _list(json['fuel'], FuelEntry.fromJson)
    ..services = _list(json['services'], ServiceEntry.fromJson)
    ..documents = _list(json['documents'], VehicleDocument.fromJson)
    ..expenses = _list(json['expenses'], ExpenseEntry.fromJson)
    ..owner = json['owner'] as String? ?? ''
    ..nickname = json['nickname'] as String? ?? ''
    ..city = json['city'] as String? ?? ''
    ..avatarPath = json['avatarPath'] as String?
    ..pricePerGallon =
        (json['pricePerGallon'] as num?)?.toDouble() ?? defaultPricePerGallon
    ..notifications = json['notifications'] as bool? ?? true
    ..reminders = json['reminders'] as bool? ?? true
    ..dailyReminders = json['dailyReminders'] as bool? ?? true
    ..themeMode = switch (json['themeMode']) {
      'light' => 'light',
      'dark' => 'dark',
      _ => 'system',
    }
    ..morningReminder = _minutes(
      json['morningReminder'],
      defaultMorningReminder,
    )
    ..eveningReminder = _minutes(
      json['eveningReminder'],
      defaultEveningReminder,
    );
}

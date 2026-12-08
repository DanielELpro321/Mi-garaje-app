import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/garage_store.dart';
import '../data/image_storage.dart';
import '../models/models.dart';
import '../utils/formatters.dart';

enum AlertLevel { warning, danger }

/// Aviso que se muestra en Inicio (documento o mantenimiento por vencer).
class GarageAlert {
  const GarageAlert(this.title, this.subtitle, this.level);

  final String title;
  final String subtitle;
  final AlertLevel level;
}

/// Estado de la app y todas las operaciones sobre los datos.
///
/// Los métodos que modifican datos guardan y notifican; si el guardado falla
/// lanzan la excepción para que la interfaz muestre el error.
class GarageController extends ChangeNotifier {
  GarageController({GarageStore? store}) : _store = store ?? GarageStore();

  final GarageStore _store;

  GarageData data = GarageData();
  bool loading = true;
  String? loadError;

  /// Aviso de recuperación de datos para mostrar una sola vez.
  String? loadNotice;
  String? selectedVehicleId;

  // ---------------------------------------------------------------- carga --

  Future<void> load() async {
    try {
      await ImageStorage.init();
      final result = await _store.load();
      data = result.data;
      loadNotice = result.notice;
      final migrated = _migrateImagePaths();
      selectedVehicleId = data.vehicles.isEmpty ? null : data.vehicles.first.id;
      loading = false;
      notifyListeners();
      if (migrated) await _store.save(data);
    } catch (error) {
      loadError = 'No se pudieron leer los datos guardados: $error';
      loading = false;
      notifyListeners();
    }
  }

  /// Pasa rutas absolutas antiguas a nombres de archivo.
  bool _migrateImagePaths() {
    var changed = false;
    String? migrate(String? path) {
      final next = ImageStorage.migrate(path);
      if (next != path) changed = true;
      return next;
    }

    for (final v in data.vehicles) {
      v.imagePath = migrate(v.imagePath);
    }
    for (final d in data.documents) {
      d.imagePath = migrate(d.imagePath);
    }
    data.avatarPath = migrate(data.avatarPath);
    return changed;
  }

  Future<void> _commit() async {
    notifyListeners();
    await _store.save(data);
  }

  // ------------------------------------------------------------ consultas --

  Vehicle? get vehicle {
    for (final item in data.vehicles) {
      if (item.id == selectedVehicleId) return item;
    }
    return data.vehicles.isEmpty ? null : data.vehicles.first;
  }

  List<ServiceEntry> servicesFor(Vehicle? v) =>
      data.services.where((e) => e.vehicleId == v?.id).toList();

  List<FuelEntry> fuelFor(Vehicle? v) =>
      data.fuel.where((e) => e.vehicleId == v?.id).toList();

  List<ExpenseEntry> expensesFor(Vehicle? v) =>
      data.expenses.where((e) => e.vehicleId == v?.id).toList();

  List<VehicleDocument> documentsFor(Vehicle? v) =>
      data.documents.where((e) => e.vehicleId == v?.id).toList();

  VehicleDocument? documentOf(Vehicle? v, String name) {
    VehicleDocument? found;
    for (final d in data.documents) {
      if (d.vehicleId == v?.id && d.name == name) found = d;
    }
    return found;
  }

  static bool _inMonth(String date, DateTime month) {
    final d = DateTime.tryParse(date);
    return d != null && d.year == month.year && d.month == month.month;
  }

  /// Gasto en combustible de [v] por mes, del más antiguo al actual.
  List<double> monthlyFuel(Vehicle? v, {int months = 6, DateTime? now}) {
    final today = now ?? DateTime.now();
    final fuel = fuelFor(v);
    return List<double>.generate(months, (index) {
      final month = DateTime(today.year, today.month - (months - 1) + index);
      return fuel
          .where((e) => _inMonth(e.date, month))
          .fold<double>(0, (sum, e) => sum + e.amount);
    });
  }

  double monthFuelSpend(Vehicle? v, {DateTime? now}) =>
      monthlyFuel(v, months: 1, now: now).single;

  int monthFuelCount(Vehicle? v, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return fuelFor(v).where((e) => _inMonth(e.date, today)).length;
  }

  double monthExpenseSpend(Vehicle? v, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return expensesFor(v)
        .where((e) => _inMonth(e.date, today))
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  /// Rendimiento en km/galón entre la primera y la última carga.
  String consumption(Vehicle v) {
    final entries = fuelFor(v)..sort((a, b) => a.km.compareTo(b.km));
    if (entries.length < 2) return '—';
    final distance = entries.last.km - entries.first.km;
    final gallons = entries
        .skip(1)
        .fold<double>(
          0,
          (sum, e) =>
              sum + (e.pricePerGallon <= 0 ? 0 : e.amount / e.pricePerGallon),
        );
    if (distance <= 0 || gallons <= 0) return '—';
    return '${(distance / gallons).round()} km/gal';
  }

  /// Km hasta el próximo mantenimiento periódico, o `null` si no hay.
  int? nextServiceKm(Vehicle v) {
    final periodic = servicesFor(v).where((s) => s.isPeriodic);
    if (periodic.isEmpty) return null;
    return math.max(0, periodic.map((s) => s.remaining(v.km)).reduce(math.min));
  }

  /// Avisos de documentos vencidos/por vencer y mantenimientos vencidos.
  List<GarageAlert> alertsFor(Vehicle? v, {DateTime? now}) {
    if (v == null || !data.reminders) return const [];
    final alerts = <GarageAlert>[];
    for (final d in documentsFor(v)) {
      final status = d.status(now);
      if (status == DocumentStatus.valid) continue;
      alerts.add(
        GarageAlert(
          d.name,
          status == DocumentStatus.expired
              ? 'Venció el ${dateLabel(d.expiry)}'
              : status == DocumentStatus.expiresToday
              ? 'Vence hoy'
              : 'Vence en ${d.daysLeft(now)} días (${dateLabel(d.expiry)})',
          status == DocumentStatus.expiringSoon
              ? AlertLevel.warning
              : AlertLevel.danger,
        ),
      );
    }
    for (final s in servicesFor(v).where((s) => s.isPeriodic)) {
      final remaining = s.remaining(v.km);
      if (remaining > 300) continue;
      alerts.add(
        GarageAlert(
          s.name,
          remaining <= 0
              ? 'Mantenimiento vencido'
              : 'Faltan $remaining km para el mantenimiento',
          remaining <= 0 ? AlertLevel.danger : AlertLevel.warning,
        ),
      );
    }
    return alerts;
  }

  // ------------------------------------------------------------ vehículos --

  void selectVehicle(String id) {
    selectedVehicleId = id;
    notifyListeners();
  }

  Future<void> addVehicle(Vehicle v) async {
    data.vehicles.add(v);
    selectedVehicleId = v.id;
    await _commit();
  }

  /// Guarda cambios de [v] y borra la imagen anterior si quedó sin uso.
  Future<void> updateVehicle(Vehicle v, {String? previousImage}) async {
    await _commit();
    if (previousImage != v.imagePath) await discardImageIfUnused(previousImage);
  }

  Future<void> setVehicleImage(Vehicle v, String? image) async {
    final previous = v.imagePath;
    v.imagePath = image;
    await updateVehicle(v, previousImage: previous);
  }

  Future<void> deleteVehicle(Vehicle v) async {
    final images = [v.imagePath, ...documentsFor(v).map((d) => d.imagePath)];
    data.vehicles.removeWhere((e) => e.id == v.id);
    data.fuel.removeWhere((e) => e.vehicleId == v.id);
    data.services.removeWhere((e) => e.vehicleId == v.id);
    data.documents.removeWhere((e) => e.vehicleId == v.id);
    data.expenses.removeWhere((e) => e.vehicleId == v.id);
    if (selectedVehicleId == v.id) {
      selectedVehicleId = data.vehicles.isEmpty ? null : data.vehicles.first.id;
    }
    await _commit();
    for (final image in images) {
      await discardImageIfUnused(image);
    }
  }

  // ------------------------------------------------- combustible y servicio --

  Future<void> addFuel(Vehicle v, FuelEntry entry) async {
    data.fuel.add(entry);
    v.km = math.max(v.km, entry.km);
    data.pricePerGallon = entry.pricePerGallon;
    await _commit();
  }

  Future<void> addService(ServiceEntry entry) async {
    data.services.add(entry);
    await _commit();
  }

  Future<void> markServiceDone(ServiceEntry service, Vehicle v) async {
    service
      ..lastKm = v.km
      ..date = todayIso();
    await _commit();
  }

  Future<void> deleteService(ServiceEntry service) async {
    data.services.removeWhere((e) => e.id == service.id);
    await _commit();
  }

  // ----------------------------------------------------------- documentos --

  /// Guarda [doc] reemplazando el documento del mismo nombre de esa moto.
  Future<void> saveDocument(VehicleDocument doc) async {
    final replaced = data.documents
        .where((d) => d.vehicleId == doc.vehicleId && d.name == doc.name)
        .map((d) => d.imagePath)
        .toList();
    data.documents.removeWhere(
      (d) => d.vehicleId == doc.vehicleId && d.name == doc.name,
    );
    data.documents.add(doc);
    await _commit();
    for (final image in replaced) {
      if (image != doc.imagePath) await discardImageIfUnused(image);
    }
  }

  Future<void> deleteDocument(VehicleDocument doc) async {
    data.documents.removeWhere((e) => e.id == doc.id);
    await _commit();
    await discardImageIfUnused(doc.imagePath);
  }

  // --------------------------------------------------------------- gastos --

  Future<void> addExpense(ExpenseEntry entry) async {
    data.expenses.add(entry);
    await _commit();
  }

  Future<void> deleteExpense(ExpenseEntry entry) async {
    data.expenses.removeWhere((e) => e.id == entry.id);
    await _commit();
  }

  // --------------------------------------------------------------- perfil --

  Future<void> updateProfile({
    required String owner,
    required String nickname,
    required String city,
    required String? avatarPath,
  }) async {
    final previous = data.avatarPath;
    data
      ..owner = owner
      ..nickname = nickname
      ..city = city
      ..avatarPath = avatarPath;
    await _commit();
    if (previous != avatarPath) await discardImageIfUnused(previous);
  }

  Future<void> setPricePerGallon(double value) async {
    data.pricePerGallon = value;
    await _commit();
  }

  Future<void> setReminders(bool value) async {
    data.reminders = value;
    await _commit();
  }

  Future<void> setThemeMode(String mode) async {
    data.themeMode = mode;
    await _commit();
  }

  Future<void> setDailyReminders(bool value) async {
    data.dailyReminders = value;
    await _commit();
  }

  /// Cambia la hora del recordatorio de la mañana o de la tarde.
  Future<void> setReminderTime({
    required bool morning,
    required int minutes,
  }) async {
    if (morning) {
      data.morningReminder = minutes;
    } else {
      data.eveningReminder = minutes;
    }
    await _commit();
  }

  /// Reemplaza todos los datos (restaurar respaldo).
  Future<void> replaceAll(GarageData next) async {
    data = next;
    selectedVehicleId = data.vehicles.isEmpty ? null : data.vehicles.first.id;
    await _commit();
  }

  // ------------------------------------------------------------- imágenes --

  bool isImageInUse(String path) => data.imagePaths.contains(path);

  /// Borra el archivo si ya ningún registro lo usa (p. ej. foto elegida en un
  /// formulario que luego se canceló, o imagen reemplazada).
  Future<void> discardImageIfUnused(String? path) async {
    if (path == null || ImageStorage.isAsset(path) || isImageInUse(path)) {
      return;
    }
    await ImageStorage.delete(path);
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mi_garaje/data/garage_store.dart';
import 'package:mi_garaje/data/image_storage.dart';
import 'package:mi_garaje/models/models.dart';
import 'package:mi_garaje/state/garage_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Vehicle _moto(String id, {int km = 10000}) =>
    Vehicle(id: id, brand: 'Honda', model: id, year: 2022, cc: 125, km: km);

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mi_garaje_ctrl_test');
    ImageStorage.debugSetDirectory(dir.path);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<GarageController> loaded(GarageData data) async {
    SharedPreferences.setMockInitialValues({
      GarageStore.dataKey: jsonEncode(data.toJson()),
    });
    final c = GarageController();
    await c.load();
    return c;
  }

  test('eliminar una moto borra también sus gastos e imágenes', () async {
    File('${dir.path}/doc_1.jpg').writeAsBytesSync([1, 2, 3]);
    final data = GarageData()
      ..vehicles.addAll([_moto('a'), _moto('b')])
      ..expenses.addAll([
        ExpenseEntry(
          vehicleId: 'a',
          description: 'x',
          amount: 1,
          date: '2026-01-01',
        ),
        ExpenseEntry(
          vehicleId: 'b',
          description: 'y',
          amount: 2,
          date: '2026-01-01',
        ),
      ])
      ..documents.add(
        VehicleDocument(
          vehicleId: 'a',
          name: 'SOAT',
          expiry: '2027-01-01',
          imagePath: 'doc_1.jpg',
        ),
      );
    final c = await loaded(data);

    await c.deleteVehicle(c.data.vehicles.first);

    expect(c.data.vehicles.map((v) => v.id), ['b']);
    expect(c.data.expenses.map((e) => e.vehicleId), ['b']);
    expect(c.data.documents, isEmpty);
    expect(File('${dir.path}/doc_1.jpg').existsSync(), isFalse);
  });

  test('las estadísticas solo cuentan la moto seleccionada', () async {
    final now = DateTime(2026, 12, 2);
    FuelEntry fuel(String v, double amount) => FuelEntry(
      vehicleId: v,
      date: '2026-12-01',
      station: '',
      amount: amount,
      pricePerGallon: 16000,
      km: 1,
    );
    final c = await loaded(
      GarageData()
        ..vehicles.addAll([_moto('a'), _moto('b')])
        ..fuel.addAll([fuel('a', 20000), fuel('b', 50000)]),
    );

    final a = c.data.vehicles.first;
    expect(c.monthFuelSpend(a, now: now), 20000);
    expect(c.monthFuelCount(a, now: now), 1);
    expect(c.monthlyFuel(a, now: now), [0, 0, 0, 0, 0, 20000]);
  });

  test('avisos de documentos por vencer y mantenimientos vencidos', () async {
    final now = DateTime(2026, 12, 2);
    final c = await loaded(
      GarageData()
        ..vehicles.add(_moto('a', km: 10000))
        ..documents.addAll([
          VehicleDocument(vehicleId: 'a', name: 'SOAT', expiry: '2026-12-12'),
          VehicleDocument(
            vehicleId: 'a',
            name: 'Tecnomecánica',
            expiry: '2026-11-01',
          ),
          VehicleDocument(
            vehicleId: 'a',
            name: 'Licencia',
            expiry: '2030-01-01',
          ),
        ])
        ..services.addAll([
          ServiceEntry(
            vehicleId: 'a',
            name: 'Aceite',
            intervalKm: 3000,
            lastKm: 6000,
            cost: 0,
            date: '2026-01-01',
          ),
          // Eventual: nunca debe aparecer como vencido.
          ServiceEntry(
            vehicleId: 'a',
            name: 'Pegar cables',
            lastKm: 1000,
            cost: 0,
            date: '2026-01-01',
          ),
        ]),
    );
    final v = c.vehicle!;

    final alerts = c.alertsFor(v, now: now);
    expect(alerts.map((a) => a.title), ['SOAT', 'Tecnomecánica', 'Aceite']);
    expect(alerts[0].level, AlertLevel.warning);
    expect(alerts[1].level, AlertLevel.danger);
    expect(alerts[2].level, AlertLevel.danger);
    expect(c.nextServiceKm(v), 0);

    await c.setReminders(false);
    expect(c.alertsFor(v, now: now), isEmpty);
  });

  test('guardar un documento reemplaza el anterior del mismo tipo', () async {
    File('${dir.path}/old.jpg').writeAsBytesSync([1]);
    final c = await loaded(
      GarageData()
        ..vehicles.add(_moto('a'))
        ..documents.add(
          VehicleDocument(
            vehicleId: 'a',
            name: 'SOAT',
            expiry: '2026-01-01',
            imagePath: 'old.jpg',
          ),
        ),
    );

    await c.saveDocument(
      VehicleDocument(vehicleId: 'a', name: 'SOAT', expiry: '2027-01-01'),
    );

    expect(c.data.documents, hasLength(1));
    expect(c.data.documents.single.expiry, '2027-01-01');
    expect(File('${dir.path}/old.jpg').existsSync(), isFalse);
  });

  test('migra rutas absolutas antiguas a nombres de archivo', () async {
    File('${dir.path}/vehicle_1.png').writeAsBytesSync([1]);
    final moto = _moto('a')
      ..imagePath =
          '/var/mobile/Containers/Data/Application/OLD-UUID/Documents/vehicle_1.png';
    final c = await loaded(GarageData()..vehicles.add(moto));

    expect(c.vehicle!.imagePath, 'vehicle_1.png');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(GarageStore.dataKey), contains('"vehicle_1.png"'));
  });

  group('GarageStore', () {
    test('recupera la copia anterior si el JSON está dañado', () async {
      final good = GarageData()..owner = 'Daniel';
      SharedPreferences.setMockInitialValues({
        GarageStore.dataKey: '{dañado',
        GarageStore.backupKey: jsonEncode(good.toJson()),
      });

      final result = await GarageStore().load();

      expect(result.data.owner, 'Daniel');
      expect(result.notice, isNotNull);
    });

    test('sin copia válida empieza vacío sin quedar trabado', () async {
      SharedPreferences.setMockInitialValues({GarageStore.dataKey: '{dañado'});

      final result = await GarageStore().load();

      expect(result.data.vehicles, isEmpty);
      expect(result.notice, isNotNull);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().any((k) => k.startsWith(GarageStore.corruptPrefix)),
        isTrue,
      );
    });

    test('guardar conserva la versión anterior como copia', () async {
      SharedPreferences.setMockInitialValues({});
      final store = GarageStore();
      await store.save(GarageData()..owner = 'uno');
      await store.save(GarageData()..owner = 'dos');

      final prefs = await SharedPreferences.getInstance();
      expect(
        GarageStore.decode(prefs.getString(GarageStore.backupKey)!).owner,
        'uno',
      );
    });
  });
}

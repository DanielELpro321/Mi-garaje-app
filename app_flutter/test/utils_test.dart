import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mi_garaje/data/image_storage.dart';
import 'package:mi_garaje/models/models.dart';
import 'package:mi_garaje/services/background_remover.dart';
import 'package:mi_garaje/utils/formatters.dart';

void main() {
  test('parseAmount entiende montos colombianos', () {
    expect(parseAmount('20000'), 20000);
    expect(parseAmount('20.000'), 20000);
    expect(parseAmount('\$ 1.234.567'), 1234567);
    expect(parseAmount('20,000'), 20000);
    expect(parseAmount('12500,50'), 12500.5);
    expect(parseAmount('12.500,50'), 12500.5);
    expect(parseAmount('12.5'), 12.5);
    expect(parseAmount(''), isNull);
    expect(parseAmount('abc'), isNull);
    expect(parseWholeNumber('15.000'), 15000);
  });

  test('initialsOf usa dos palabras', () {
    expect(initialsOf('Daniel Vega'), 'DV');
    expect(initialsOf('  daniel  '), 'D');
    expect(initialsOf(''), 'MG');
  });

  test('migrateStoredPath solo migra si el archivo existe', () {
    const dir = '/new/Documents';
    bool exists(String p) => p == '/new/Documents/vehicle_1.png';
    expect(
      migrateStoredPath('/old/Documents/vehicle_1.png', dir, exists),
      'vehicle_1.png',
    );
    expect(migrateStoredPath('/tmp/otro.jpg', dir, exists), '/tmp/otro.jpg');
    expect(migrateStoredPath('vehicle_1.png', dir, exists), 'vehicle_1.png');
    expect(
      migrateStoredPath('assets/images/yamaha_r15.png', dir, exists),
      'assets/images/yamaha_r15.png',
    );
    expect(migrateStoredPath(null, dir, exists), isNull);
  });

  test('estado del documento según los días restantes', () {
    final now = DateTime(2026, 12, 2, 18);
    VehicleDocument doc(String expiry) =>
        VehicleDocument(vehicleId: 'a', name: 'SOAT', expiry: expiry);

    expect(doc('2026-12-02').status(now), DocumentStatus.expiresToday);
    expect(doc('2026-12-01').status(now), DocumentStatus.expired);
    expect(doc('2026-12-03').daysLeft(now), 1);
    expect(doc('2026-12-03').statusLabel(now), 'Vigente - Faltan 1 día');
    expect(doc('2027-01-01').status(now), DocumentStatus.expiringSoon);
    expect(doc('2027-06-01').status(now), DocumentStatus.valid);
  });

  group('removeBackgroundSync', () {
    Uint8List photo({bool withSubject = true}) {
      // JPEG/PNG sin canal alfa, como las fotos reales.
      final image = img.Image(width: 60, height: 40, numChannels: 3);
      img.fill(image, color: img.ColorRgb8(250, 250, 250));
      if (withSubject) {
        img.fillRect(
          image,
          x1: 20,
          y1: 10,
          x2: 40,
          y2: 30,
          color: img.ColorRgb8(200, 20, 20),
        );
      }
      return Uint8List.fromList(img.encodePng(image));
    }

    test('vuelve transparente el fondo y conserva la moto', () {
      final result = img.decodePng(removeBackgroundSync(photo())!)!;
      expect(result.numChannels, 4);
      expect(result.getPixel(0, 0).a, 0);
      expect(result.getPixel(59, 39).a, 0);
      final center = result.getPixel(30, 20);
      expect(center.a, 255);
      expect(center.r, 200);
    });

    test('reduce fotos grandes', () {
      final big = img.Image(width: 3000, height: 2000, numChannels: 3);
      img.fill(big, color: img.ColorRgb8(250, 250, 250));
      img.fillRect(
        big,
        x1: 1000,
        y1: 600,
        x2: 2000,
        y2: 1400,
        color: img.ColorRgb8(20, 20, 200),
      );
      final out = removeBackgroundSync(
        Uint8List.fromList(img.encodeJpg(big)),
        maxSide: 300,
      )!;
      final result = img.decodePng(out)!;
      expect(result.width, 300);
      expect(result.height, 200);
    });

    test('devuelve null si no hay fondo separable', () {
      expect(removeBackgroundSync(photo(withSubject: false)), isNull);
      expect(removeBackgroundSync(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });
}

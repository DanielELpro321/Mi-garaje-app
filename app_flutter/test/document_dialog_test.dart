import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_garaje/data/garage_store.dart';
import 'package:mi_garaje/data/image_storage.dart';
import 'package:mi_garaje/main.dart';
import 'package:mi_garaje/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(
    () => ImageStorage.debugSetDirectory(
      Directory.systemTemp.createTempSync('mi_garaje_doc_test').path,
    ),
  );

  Future<void> pumpWithMoto(WidgetTester tester) async {
    final data = GarageData()
      ..vehicles.add(
        Vehicle(
          id: 'moto-1',
          brand: 'Honda',
          model: 'CB 125',
          year: 2022,
          cc: 125,
          km: 5000,
        ),
      );
    SharedPreferences.setMockInitialValues({
      GarageStore.dataKey: jsonEncode(data.toJson()),
    });
    await tester.binding.setSurfaceSize(const Size(430, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const GarageApp());
    await tester.pumpAndSettle();
  }

  testWidgets('la fecha elegida para el SOAT se guarda (regresión)', (
    tester,
  ) async {
    await pumpWithMoto(tester);

    await tester.tap(find.text('Subir SOAT'));
    await tester.pumpAndSettle();

    // Se abre el formulario directo, sin selector de fotos obligatorio.
    expect(find.text('Subir SOAT'), findsWidgets);
    final details = tester.widget<TextField>(
      find.byKey(const ValueKey('document-details')),
    );
    expect(details.controller!.text, isEmpty);

    final initial = DateTime.now().add(const Duration(days: 365));
    final day = initial.day == 15 ? 16 : 15;
    final expected = DateTime(initial.year, initial.month, day);

    await tester.tap(find.byKey(const ValueKey('document-expiry')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('$day'));
    await tester.tap(find.text('ACEPTAR'));
    await tester.pumpAndSettle();

    final label =
        '${day.toString().padLeft(2, '0')}/${expected.month.toString().padLeft(2, '0')}/${expected.year}';
    expect(find.text(label), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final saved = GarageStore.decode(prefs.getString(GarageStore.dataKey)!);
    expect(saved.documents, hasLength(1));
    expect(saved.documents.single.name, 'SOAT');
    expect(
      saved.documents.single.expiry,
      '${expected.year}-${expected.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
    );
    expect(saved.documents.single.details, isEmpty);
    expect(find.text('Ver SOAT'), findsOneWidget);
  });
}

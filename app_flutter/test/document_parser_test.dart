import 'package:flutter_test/flutter_test.dart';
import 'package:mi_garaje/services/document_parser.dart';

void main() {
  final now = DateTime(2026, 12, 2);

  test('SOAT con vigencia desde/hasta en la misma línea', () {
    const text = '''
SEGURO OBLIGATORIO DE ACCIDENTES DE TRÁNSITO
SEGUROS DEL ESTADO S.A.
PÓLIZA No. 1234567890
PLACA: ABC12D
VIGENCIA DESDE 15/11/2026 HASTA 14/11/2027
FECHA DE EXPEDICIÓN 14/11/2026
''';
    final scan = parseDocumentText(text, now: now);
    expect(scan.expiry, DateTime(2027, 11, 14));
    expect(scan.start, DateTime(2026, 11, 15));
    expect(scan.insurer, 'Seguros del Estado');
    expect(scan.policy, '1234567890');
    expect(scan.plate, 'ABC12D');
    expect(scan.details, contains('Póliza: 1234567890'));
  });

  test('SOAT en tabla: encabezados en una línea y fechas en la siguiente', () {
    const text = '''
SURA
FECHA INICIO VIGENCIA   FECHA FIN VIGENCIA
2026-03-10              2027-03-09
PLACA XYZ 98E
''';
    final scan = parseDocumentText(text, now: now);
    expect(scan.expiry, DateTime(2027, 3, 9));
    expect(scan.insurer, 'SURA');
    expect(scan.plate, 'XYZ98E');
  });

  test('fechas con mes en letras', () {
    const text = 'Vigente hasta el 3 de marzo de 2027\nExpedido 4 MAR 2026';
    expect(parseDocumentText(text, now: now).expiry, DateTime(2027, 3, 3));
  });

  test('tecnomecánica: ignora fecha de revisión y de matrícula', () {
    const text = '''
CERTIFICADO DE REVISIÓN TÉCNICO-MECÁNICA
CDA MOTOS DEL NORTE S.A.S.
FECHA DE REVISIÓN: 20/01/2026
FECHA DE MATRÍCULA: 05/06/2019
FECHA DE VENCIMIENTO: 20/01/2027
''';
    final scan = parseDocumentText(text, now: now);
    expect(scan.expiry, DateTime(2027, 1, 20));
    expect(scan.center, 'CDA MOTOS DEL NORTE S.A.S.');
  });

  test('sin palabras clave toma la fecha razonable más tardía', () {
    const text = 'xx 01/02/2026 yy 31/01/2027 nacimiento 1990';
    expect(parseDocumentText(text, now: now).expiry, DateTime(2027, 1, 31));
  });

  test('sin fechas válidas no inventa nada', () {
    final scan = parseDocumentText('foto borrosa 31/02/2027 \$ 1.234.567');
    expect(scan.expiry, isNull);
  });

  test('samePlate ignora espacios y guiones', () {
    expect(samePlate('abc 12d', 'ABC-12D'), isTrue);
    expect(samePlate('ABC12D', 'ABC12E'), isFalse);
  });

  test('SOAT Seguros Mundial con casillas AÑO MES DÍA', () {
    // Orden aproximado en que ML Kit devuelve los bloques de esta póliza.
    const text = '''
SOAT
PÓLIZA DE SEGURO DE DAÑOS CORPORALES CAUSADOS A LAS PERSONAS EN ACCIDENTES DE TRÁNSITO
FECHA DE EXPEDICIÓN
AÑO MES DÍA
2026 9 25
VIGENCIA
DESDE
LAS 00
HORAS
DEL
AÑO MES DÍA
2026 9 26
HASTA
LAS 23:59
HORAS
DEL
AÑO MES DÍA
2027 9 25
ASEGURADORA
seguros
mundial
No. DE PÓLIZA
98573770 -
618027128
PLACA No.
ZRK16D
CLASE DE VEHÍCULO
MOTOCICLETA
MODELO
2016
Digitally signed by COMPAÑIA
MUNDIAL DE SEGUROS S.A.
Date: 2026.09.25 10:04:57 -05:00
''';
    final scan = parseDocumentText(text, now: now);
    expect(scan.expiry, DateTime(2027, 9, 25));
    expect(scan.start, DateTime(2026, 9, 26));
    expect(scan.insurer, 'Seguros Mundial');
    expect(scan.plate, 'ZRK16D');
    expect(scan.policy, '98573770');
  });
}

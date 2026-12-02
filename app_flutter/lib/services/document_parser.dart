/// Extrae fecha de vencimiento y datos clave del texto de una foto del SOAT
/// o del certificado de revisión técnico-mecánica.
library;

import '../utils/formatters.dart';

class DocumentScan {
  const DocumentScan({
    this.expiry,
    this.start,
    this.plate,
    this.policy,
    this.insurer,
    this.center,
  });

  final DateTime? expiry;
  final DateTime? start;
  final String? plate;
  final String? policy;
  final String? insurer;

  /// Centro de diagnóstico (tecnomecánica).
  final String? center;

  bool get hasData =>
      expiry != null ||
      plate != null ||
      policy != null ||
      insurer != null ||
      center != null;

  /// Texto para el campo "Detalles".
  String get details {
    final lines = <String>[
      if (insurer != null) 'Aseguradora: $insurer',
      if (policy != null) 'Póliza: $policy',
      if (center != null) 'CDA: $center',
      if (plate != null) 'Placa: $plate',
      if (start != null && expiry != null)
        'Vigencia: ${dateLabel(dateIso(start!))} - ${dateLabel(dateIso(expiry!))}',
    ];
    return lines.join('\n');
  }
}

enum _Label { end, start, none }

class _FoundDate {
  _FoundDate(this.date, this.index, this.label);

  final DateTime date;
  final int index;
  final _Label label;
}

const _months = {
  'ENE': 1, 'FEB': 2, 'MAR': 3, 'ABR': 4, 'MAY': 5, 'JUN': 6, //
  'JUL': 7, 'AGO': 8, 'SEP': 9, 'SET': 9, 'OCT': 10, 'NOV': 11, 'DIC': 12,
};

const _endWords = [
  'HASTA',
  'VENCIMIENTO',
  'VENCE',
  'VENC',
  'FIN VIGENCIA',
  'FIN DE VIGENCIA',
  'FINAL',
  'EXPIRA',
  'VALIDO HASTA',
  'VIGENTE HASTA',
  'PROXIMA REVISION',
];

const _startWords = [
  'DESDE',
  'INICIO',
  'EXPEDICION',
  'EXPEDIDO',
  'EXPEDIDA',
  'EMISION',
  'FECHA DE REVISION',
  'FECHA REVISION',
  'NACIMIENTO',
  'MATRICULA',
  'PAGO',
  'IMPRESION',
];

const _insurers = {
  'SEGUROS DEL ESTADO': 'Seguros del Estado',
  'SEGUROS MUNDIAL': 'Seguros Mundial',
  'MUNDIAL DE SEGUROS': 'Seguros Mundial',
  'LA PREVISORA': 'La Previsora',
  'PREVISORA': 'La Previsora',
  'AXA COLPATRIA': 'AXA Colpatria',
  'COLPATRIA': 'AXA Colpatria',
  'SURAMERICANA': 'SURA',
  'SURA': 'SURA',
  'SEGUROS BOLIVAR': 'Seguros Bolívar',
  'BOLIVAR': 'Seguros Bolívar',
  'ALLIANZ': 'Allianz',
  'MAPFRE': 'Mapfre',
  'LA EQUIDAD': 'La Equidad',
  'EQUIDAD SEGUROS': 'La Equidad',
  'SOLIDARIA': 'Aseguradora Solidaria',
  'HDI': 'HDI Seguros',
  'LIBERTY': 'Liberty Seguros',
  'SBS SEGUROS': 'SBS Seguros',
  'POSITIVA': 'Positiva',
};

/// Mayúsculas sin tildes, para buscar palabras clave.
String _fold(String value) => value
    .toUpperCase()
    .replaceAll('Á', 'A')
    .replaceAll('É', 'E')
    .replaceAll('Í', 'I')
    .replaceAll('Ó', 'O')
    .replaceAll('Ú', 'U')
    .replaceAll('Ü', 'U')
    .replaceAll('Ñ', 'N');

DateTime? _date(int year, int month, int day) {
  if (year < 100) year += 2000;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final d = DateTime(year, month, day);
  // Descarta fechas imposibles (31/02 -> 03/03).
  return d.month == month && d.day == day ? d : null;
}

DocumentScan parseDocumentText(String raw, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final text = _fold(raw);
  final dates = _findDates(text);

  // Fechas razonables para un documento vigente o recién vencido.
  final candidates = dates
      .where(
        (d) =>
            d.date.isAfter(DateTime(today.year - 2, today.month, today.day)) &&
            d.date.isBefore(DateTime(today.year + 3, today.month, today.day)),
      )
      .toList();

  DateTime? expiry;
  DateTime? start;
  if (candidates.isNotEmpty) {
    final ends = candidates.where((d) => d.label == _Label.end).toList();
    final pool = ends.isNotEmpty
        ? ends
        : candidates.where((d) => d.label != _Label.start).toList();
    final chosen = (pool.isEmpty ? candidates : pool)
        .map((d) => d.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    expiry = chosen;
    final earlier = candidates
        .map((d) => d.date)
        .where((d) => d.isBefore(chosen))
        .toList();
    if (earlier.isNotEmpty) {
      final s = earlier.reduce((a, b) => a.isAfter(b) ? a : b);
      // Solo se muestra como inicio si parece una vigencia (hasta ~1 año).
      if (chosen.difference(s).inDays <= 400) start = s;
    }
  }

  return DocumentScan(
    expiry: expiry,
    start: start,
    plate: _findPlate(text),
    policy: _findPolicy(text),
    insurer: _findInsurer(text),
    center: _findCenter(raw),
  );
}

List<_FoundDate> _findDates(String text) {
  final found = <_FoundDate>[];
  final taken = <(int, int)>[];
  bool overlaps(int s, int e) => taken.any((t) => s < t.$2 && e > t.$1);

  void add(RegExpMatch m, DateTime? date) {
    if (date == null || overlaps(m.start, m.end)) return;
    taken.add((m.start, m.end));
    found.add(_FoundDate(date, m.start, _labelFor(text, m.start)));
  }

  // 2026-12-01 / 2026/12/01
  for (final m in RegExp(
    r'\b(20\d{2})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{1,2})\b',
  ).allMatches(text)) {
    add(m, _date(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)));
  }
  // 01/12/2026, 01-12-26, 01.12.2026
  for (final m in RegExp(
    r'\b(\d{1,2})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{4}|\d{2})\b',
  ).allMatches(text)) {
    add(m, _date(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!)));
  }
  // 1 DIC 2026, 01-DIC-2026, 1 DE DICIEMBRE DE 2026
  for (final m in RegExp(
    r'\b(\d{1,2})\s*(?:DE\s+)?[/\-.]?\s*(ENE|FEB|MAR|ABR|MAY|JUN|JUL|AGO|SEP|SET|OCT|NOV|DIC)[A-Z]*\.?\s*[/\-.]?\s*(?:DE(?:L)?\s+)?(\d{4})\b',
  ).allMatches(text)) {
    add(m, _date(int.parse(m[3]!), _months[m[2]!]!, int.parse(m[1]!)));
  }
  // Casillas AÑO MES DÍA: "2026 12 01"
  for (final m in RegExp(
    r'\b(20\d{2})\s+(\d{1,2})\s+(\d{1,2})\b',
  ).allMatches(text)) {
    add(m, _date(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)));
  }
  return found;
}

/// Mira la palabra clave más cercana antes de la fecha: en la misma línea o,
/// si es una tabla, en la línea anterior.
_Label _labelFor(String text, int index) {
  final lineStart = text.lastIndexOf('\n', index - 1) + 1;
  var context = text.substring(lineStart, index);
  if (context.trim().isEmpty || !_hasLetters(context)) {
    final prevStart = lineStart >= 2
        ? text.lastIndexOf('\n', lineStart - 2) + 1
        : 0;
    context = text.substring(prevStart, index);
  }
  var bestPos = -1;
  var label = _Label.none;
  for (final w in _endWords) {
    final p = context.lastIndexOf(w);
    if (p > bestPos) {
      bestPos = p;
      label = _Label.end;
    }
  }
  for (final w in _startWords) {
    final p = context.lastIndexOf(w);
    if (p > bestPos) {
      bestPos = p;
      label = _Label.start;
    }
  }
  return label;
}

bool _hasLetters(String s) => RegExp('[A-Z]{3,}').hasMatch(s);

String? _findPlate(String text) {
  // Moto: ABC12D. Carro: ABC123.
  final labeled = RegExp(
    r'PLACA\S*\s*(?:NO\.?|N°|#)?\s*[:.]?\s*([A-Z]{3})\s?-?\s?(\d{2}[A-Z]|\d{3})\b',
  ).firstMatch(text);
  final m =
      labeled ?? RegExp(r'\b([A-Z]{3})\s?-?\s?(\d{2}[A-Z])\b').firstMatch(text);
  return m == null ? null : '${m[1]}${m[2]}';
}

String? _findPolicy(String text) {
  final m = RegExp(
    r'POLIZA\s*(?:NO\.?|N°|NUMERO|NRO\.?|#)?\s*[:.]?\s*(\d[\d\-]{5,})',
  ).firstMatch(text);
  return m?[1];
}

String? _findInsurer(String text) {
  for (final entry in _insurers.entries) {
    // El OCR puede partir el nombre en varias líneas ("SEGUROS\nMUNDIAL").
    final pattern = entry.key.split(' ').join(r'\s+');
    if (RegExp('\\b$pattern\\b').hasMatch(text)) return entry.value;
  }
  return null;
}

String? _findCenter(String raw) {
  for (final line in raw.split('\n')) {
    final folded = _fold(line);
    if (RegExp(r'\bCDA\b').hasMatch(folded) ||
        folded.contains('CENTRO DE DIAGNOSTICO')) {
      final clean = line.trim();
      if (clean.length > 3) {
        return clean.length > 60 ? clean.substring(0, 60) : clean;
      }
    }
  }
  return null;
}

/// Compara placas ignorando espacios y guiones.
bool samePlate(String a, String b) {
  String norm(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return norm(a) == norm(b);
}

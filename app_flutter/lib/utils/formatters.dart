/// Utilidades puras de formato y parseo (sin dependencias de Flutter).
library;

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

/// Fecha en formato `AAAA-MM-DD`.
String dateIso(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String todayIso() => dateIso(DateTime.now());

/// `$ 20.000` (pesos colombianos, sin decimales).
String money(num value) {
  final digits = value.round().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '\$ $grouped';
}

/// `DD/MM/AAAA`.
String dateLabel(String value) {
  final d = DateTime.tryParse(value);
  if (d == null) return value;
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

const _months = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', //
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

/// `5 de Marzo, 2027`.
String longDateLabel(String value) {
  final d = DateTime.tryParse(value);
  if (d == null) return value;
  return '${d.day} de ${_months[d.month - 1]}, ${d.year}';
}

/// `ENE`, `FEB`...
String monthShort(int month) =>
    _months[month - 1].substring(0, 3).toUpperCase();

/// Iniciales para el avatar: "Daniel Vega" -> "DV".
String initialsOf(String name, {String fallback = 'MG'}) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return fallback;
  return words.take(2).map((w) => w[0]).join().toUpperCase();
}

/// Interpreta montos escritos a mano: `20000`, `20.000`, `20,000`,
/// `1.234.567`, `12500,50`, `12.500,50`, `$ 20.000`.
/// Devuelve `null` si no es un número.
double? parseAmount(String input) {
  var value = input.replaceAll(RegExp(r'[\s$]'), '');
  if (value.isEmpty) return null;
  final hasDot = value.contains('.');
  final hasComma = value.contains(',');
  if (hasDot && hasComma) {
    // El último separador es el decimal.
    if (value.lastIndexOf(',') > value.lastIndexOf('.')) {
      value = value.replaceAll('.', '').replaceAll(',', '.');
    } else {
      value = value.replaceAll(',', '');
    }
  } else if (hasDot) {
    if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(value)) {
      value = value.replaceAll('.', '');
    }
  } else if (hasComma) {
    if (RegExp(r'^\d{1,3}(,\d{3})+$').hasMatch(value)) {
      value = value.replaceAll(',', '');
    } else {
      value = value.replaceAll(',', '.');
    }
  }
  return double.tryParse(value);
}

/// Entero tolerante a separadores de miles (`15.000` -> 15000).
int? parseWholeNumber(String input) => parseAmount(input)?.round();

/// Texto de monto para un campo editable (sin decimales si es entero).
String amountText(double value) =>
    value.toStringAsFixed(value % 1 == 0 ? 0 : 2);

/// `12480` -> `12.480`.
String fmtThousands(num value) => value
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// `12.480 km`.
String fmtKm(num km) => '${fmtThousands(km)} km';

/// `Martes, 8 de diciembre`.
String weekdayLabel(DateTime d) {
  const days = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
  ];
  return '${days[d.weekday - 1]}, ${d.day} de ${_months[d.month - 1].toLowerCase()}';
}

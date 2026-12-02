import '../utils/formatters.dart';

class Vehicle {
  Vehicle({
    String? id,
    required this.brand,
    required this.model,
    required this.year,
    required this.cc,
    required this.km,
    this.plate = '',
    this.color = '',
    this.imagePath,
  }) : id = id ?? newId();

  final String id;
  String brand;
  String model;
  int year;
  int cc;
  int km;
  String plate;
  String color;

  /// `assets/...` o el nombre de un archivo dentro de la carpeta de la app.
  String? imagePath;

  String get title => '$brand $model'.trim();

  Map<String, Object?> toJson() => {
    'id': id,
    'brand': brand,
    'model': model,
    'year': year,
    'cc': cc,
    'km': km,
    'plate': plate,
    'color': color,
    'imagePath': imagePath,
  };

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: json['id'] as String?,
    brand: json['brand'] as String? ?? '',
    model: json['model'] as String? ?? '',
    year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
    cc: (json['cc'] as num?)?.toInt() ?? 150,
    km: (json['km'] as num?)?.toInt() ?? 0,
    plate: json['plate'] as String? ?? '',
    color: json['color'] as String? ?? '',
    imagePath: json['imagePath'] as String?,
  );
}

/// Imagen incluida en la app para modelos conocidos.
String? autoVehicleImage(String brand, String model) {
  final b = brand.trim().toLowerCase();
  final m = model.trim().toLowerCase();
  if (b == 'yamaha' && m.startsWith('r15')) {
    return 'assets/images/yamaha_r15.png';
  }
  return null;
}

import '../utils/formatters.dart';

enum DocumentStatus { valid, expiringSoon, expiresToday, expired }

class VehicleDocument {
  VehicleDocument({
    String? id,
    required this.vehicleId,
    required this.name,
    required this.expiry,
    this.details = '',
    this.imagePath,
  }) : id = id ?? newId();

  /// Días antes del vencimiento en los que el documento pasa a "por vencer".
  static const warningDays = 30;

  final String id;
  String vehicleId;
  String name;
  String expiry;
  String details;
  String? imagePath;

  /// Días que faltan para el vencimiento (negativo si ya venció).
  int? daysLeft([DateTime? now]) {
    final e = DateTime.tryParse(expiry);
    if (e == null) return null;
    final n = now ?? DateTime.now();
    return DateTime.utc(
      e.year,
      e.month,
      e.day,
    ).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  }

  DocumentStatus status([DateTime? now]) {
    final days = daysLeft(now);
    if (days == null) return DocumentStatus.valid;
    if (days < 0) return DocumentStatus.expired;
    if (days == 0) return DocumentStatus.expiresToday;
    if (days <= warningDays) return DocumentStatus.expiringSoon;
    return DocumentStatus.valid;
  }

  String statusLabel([DateTime? now]) {
    final days = daysLeft(now);
    return switch (status(now)) {
      DocumentStatus.expired => 'Vencido',
      DocumentStatus.expiresToday => 'Vence hoy',
      _ when days == null => 'Vigente',
      _ => 'Vigente - Faltan $days ${days == 1 ? 'día' : 'días'}',
    };
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'name': name,
    'expiry': expiry,
    'details': details,
    'imagePath': imagePath,
  };

  factory VehicleDocument.fromJson(Map<String, dynamic> json) =>
      VehicleDocument(
        id: json['id'] as String?,
        vehicleId: json['vehicleId'] as String? ?? '',
        name: json['name'] as String? ?? '',
        expiry: json['expiry'] as String? ?? todayIso(),
        details: json['details'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
      );
}

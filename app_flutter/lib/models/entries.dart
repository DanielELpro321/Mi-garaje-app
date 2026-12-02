import '../utils/formatters.dart';

class FuelEntry {
  FuelEntry({
    String? id,
    required this.vehicleId,
    required this.date,
    required this.station,
    required this.amount,
    required this.pricePerGallon,
    required this.km,
  }) : id = id ?? newId();

  final String id;
  String vehicleId;
  String date;
  String station;
  double amount;
  double pricePerGallon;
  int km;

  Map<String, Object?> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'date': date,
    'station': station,
    'amount': amount,
    'pricePerGallon': pricePerGallon,
    'km': km,
  };

  factory FuelEntry.fromJson(Map<String, dynamic> json) => FuelEntry(
    id: json['id'] as String?,
    vehicleId: json['vehicleId'] as String? ?? '',
    date: json['date'] as String? ?? todayIso(),
    station: json['station'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    pricePerGallon: (json['pricePerGallon'] as num?)?.toDouble() ?? 0,
    km: (json['km'] as num?)?.toInt() ?? 0,
  );
}

class ServiceEntry {
  ServiceEntry({
    String? id,
    required this.vehicleId,
    required this.name,
    this.intervalKm = 0,
    required this.lastKm,
    required this.cost,
    required this.date,
  }) : id = id ?? newId();

  final String id;
  String vehicleId;
  String name;
  int intervalKm;
  int lastKm;
  double cost;
  String date;

  int remaining(int currentKm) => intervalKm - (currentKm - lastKm);

  bool get isPeriodic => intervalKm > 0;

  Map<String, Object?> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'name': name,
    'intervalKm': intervalKm,
    'lastKm': lastKm,
    'cost': cost,
    'date': date,
  };

  factory ServiceEntry.fromJson(Map<String, dynamic> json) => ServiceEntry(
    id: json['id'] as String?,
    vehicleId: json['vehicleId'] as String? ?? '',
    name: json['name'] as String? ?? '',
    intervalKm: (json['intervalKm'] as num?)?.toInt() ?? 0,
    lastKm: (json['lastKm'] as num?)?.toInt() ?? 0,
    cost: (json['cost'] as num?)?.toDouble() ?? 0,
    date: json['date'] as String? ?? todayIso(),
  );
}

class ExpenseEntry {
  ExpenseEntry({
    String? id,
    required this.vehicleId,
    required this.description,
    required this.amount,
    required this.date,
  }) : id = id ?? newId();

  final String id;
  String vehicleId;
  String description;
  double amount;
  String date;

  Map<String, Object?> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'description': description,
    'amount': amount,
    'date': date,
  };

  factory ExpenseEntry.fromJson(Map<String, dynamic> json) => ExpenseEntry(
    id: json['id'] as String?,
    vehicleId: json['vehicleId'] as String? ?? '',
    description: json['description'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    date: json['date'] as String? ?? todayIso(),
  );
}

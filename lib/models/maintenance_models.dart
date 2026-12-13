class Asset {
  final String id;
  final String name;
  final String category;
  final String? plateOrSerial;
  final int currentOdometer;
  final bool isPinned;
  final DateTime updatedAt;

  Asset({
    required this.id,
    required this.name,
    required this.category,
    this.plateOrSerial,
    required this.currentOdometer,
    this.isPinned = false,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'plate_or_serial': plateOrSerial,
        'current_odometer': currentOdometer,
        'pinned': isPinned ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Asset.fromMap(Map<String, Object?> m) => Asset(
        id: m['id'] as String,
        name: m['name'] as String,
        category: m['category'] as String,
        plateOrSerial: m['plate_or_serial'] as String?,
        currentOdometer: (m['current_odometer'] as num?)?.toInt() ?? 0,
        isPinned: ((m['pinned'] as num?)?.toInt() ?? 0) == 1,
        updatedAt: DateTime.parse(m['updated_at'] as String),
      );
}

class ServiceLog {
  final String id;
  final String assetId;
  final String serviceType;
  final DateTime serviceDate;
  final int odometerAtService;
  final int? nextServiceKm;
  final DateTime? nextServiceDate;
  final int cost;
  final String? workshopName;
  final String? notes;
  final bool isPinned;
  final DateTime updatedAt;

  ServiceLog({
    required this.id,
    required this.assetId,
    required this.serviceType,
    required this.serviceDate,
    required this.odometerAtService,
    this.nextServiceKm,
    this.nextServiceDate,
    required this.cost,
    this.workshopName,
    this.notes,
    this.isPinned = false,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'asset_id': assetId,
        'service_type': serviceType,
        'service_date': serviceDate.toIso8601String(),
        'odometer_at_service': odometerAtService,
        'next_service_km': nextServiceKm,
        'next_service_date': nextServiceDate?.toIso8601String(),
        'cost': cost,
        'workshop_name': workshopName,
        'notes': notes,
        'pinned': isPinned ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory ServiceLog.fromMap(Map<String, Object?> m) => ServiceLog(
        id: m['id'] as String,
        assetId: m['asset_id'] as String,
        serviceType: m['service_type'] as String,
        serviceDate: DateTime.parse(m['service_date'] as String),
        odometerAtService: (m['odometer_at_service'] as num?)?.toInt() ?? 0,
        nextServiceKm: (m['next_service_km'] as num?)?.toInt(),
        nextServiceDate: m['next_service_date'] != null
            ? DateTime.tryParse(m['next_service_date'] as String)
            : null,
        cost: (m['cost'] as num?)?.toInt() ?? 0,
        workshopName: m['workshop_name'] as String?,
        notes: m['notes'] as String?,
        isPinned: ((m['pinned'] as num?)?.toInt() ?? 0) == 1,
        updatedAt: DateTime.parse(m['updated_at'] as String),
      );
}

class ServiceRule {
  final int id;
  final String category;
  final String serviceType;
  final int? intervalKm;
  final int? intervalDays;

  ServiceRule({
    required this.id,
    required this.category,
    required this.serviceType,
    this.intervalKm,
    this.intervalDays,
  });
}
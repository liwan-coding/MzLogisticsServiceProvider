import '../../core/utils/json_utils.dart';
import 'document.dart';
import 'equipment.dart';
import 'user.dart';

class Truck {
  const Truck({
    required this.id,
    this.plateNumber,
    this.type,
    this.typeLabel,
    this.capacityTons,
    this.tripLoadLimitTons,
    this.volumeCbm,
    this.cargoLengthM,
    this.cargoWidthM,
    this.cargoHeightM,
    this.axleCount,
    this.year,
    this.make,
    this.model,
    this.status,
    this.assignedDriverId,
    this.assignedDriver,
    this.equipment = const [],
    this.documents = const [],
    this.insuranceExpiresAt,
  });

  final int id;
  final String? plateNumber;
  final String? type;
  final String? typeLabel;
  final double? capacityTons;
  final double? tripLoadLimitTons;
  final double? volumeCbm;
  final double? cargoLengthM;
  final double? cargoWidthM;
  final double? cargoHeightM;
  final int? axleCount;
  final int? year;
  final String? make;
  final String? model;
  final String? status;
  final int? assignedDriverId;
  final AppUser? assignedDriver;
  final List<EquipmentItem> equipment;
  final List<CompanyDocument> documents;
  final String? insuranceExpiresAt;

  bool get isAvailable => status == 'available';
  bool get isUnavailable => status == 'maintenance' || status == 'inactive';
  bool get isBusy => status == 'assigned';

  static const defaultTripLoadLimitTons = 25.0;

  double get tripLoadTons {
    final capacity = capacityTons ?? 0;
    final limit = tripLoadLimitTons ?? defaultTripLoadLimitTons;
    if (capacity <= 0) {
      return limit > 0 ? limit : 0;
    }
    if (limit <= 0) {
      return capacity;
    }
    return limit < capacity ? limit : capacity;
  }

  bool canCarry(double plannedWeightTons) {
    return tripLoadTons + 0.0001 >= plannedWeightTons;
  }

  factory Truck.fromJson(Map<String, dynamic> json) {
    return Truck(
      id: asInt(json['id']) ?? 0,
      plateNumber: asString(json['plate_number']),
      type: asString(json['type']),
      typeLabel: asString(json['type_label']),
      capacityTons: asDouble(json['capacity_tons']),
      tripLoadLimitTons: asDouble(json['trip_load_limit_tons']),
      volumeCbm: asDouble(json['volume_cbm']),
      cargoLengthM: asDouble(json['cargo_length_m']),
      cargoWidthM: asDouble(json['cargo_width_m']),
      cargoHeightM: asDouble(json['cargo_height_m']),
      axleCount: asInt(json['axle_count']),
      year: asInt(json['year']),
      make: asString(json['make']),
      model: asString(json['model']),
      status: asString(json['status']),
      assignedDriverId: asInt(json['assigned_driver_id']),
      assignedDriver: json['assigned_driver'] is Map
          ? AppUser.fromJson(asMap(json['assigned_driver']))
          : null,
      equipment: json['equipment'] is List
          ? (json['equipment'] as List)
                .whereType<Map>()
                .map((item) => EquipmentItem.fromJson(asMap(item)))
                .toList()
          : const [],
      documents: asMapList(json['documents']).map(CompanyDocument.fromJson).toList(),
      insuranceExpiresAt: asString(json['insurance_expires_at']),
    );
  }
}

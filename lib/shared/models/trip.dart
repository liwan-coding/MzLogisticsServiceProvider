import '../../core/config/app_config.dart';
import '../../core/utils/json_utils.dart';
import 'job.dart';
import 'truck.dart';
import 'user.dart';

class ProofOfDelivery {
  const ProofOfDelivery({
    this.receiverName,
    this.receivedQuantity,
    this.otpVerified,
    this.notes,
    this.capturedAt,
    this.invoicePath,
    this.weightTicketPath,
  });

  final String? receiverName;
  final double? receivedQuantity;
  final bool? otpVerified;
  final String? notes;
  final String? capturedAt;
  final String? invoicePath;
  final String? weightTicketPath;

  factory ProofOfDelivery.fromJson(Map<String, dynamic> json) {
    return ProofOfDelivery(
      receiverName: asString(json['receiver_name']),
      receivedQuantity: asDouble(json['received_quantity']),
      otpVerified: json['otp_verified'] is bool ? json['otp_verified'] as bool : null,
      notes: asString(json['notes']),
      capturedAt: asString(json['captured_at']),
      invoicePath: asString(json['invoice_path']),
      weightTicketPath: asString(json['weight_ticket_path']),
    );
  }
}

class Trip {
  const Trip({
    required this.id,
    this.reference,
    this.sequence,
    this.status,
    this.plannedQuantity,
    this.quantityUnit,
    this.plannedWeightTons,
    this.deliveredQuantity,
    this.pickupAddress,
    this.pickupCity,
    this.pickupLat,
    this.pickupLng,
    this.deliveryAddress,
    this.deliveryCity,
    this.deliveryLat,
    this.deliveryLng,
    this.etaAt,
    this.otpCode,
    this.otpRequired = false,
    this.assignedAt,
    this.scheduledDepartureAt,
    this.job,
    this.truck,
    this.driver,
    this.proofOfDelivery,
    this.createdAt,
  });

  final int id;
  final String? reference;
  final int? sequence;
  final String? status;
  final double? plannedQuantity;
  final String? quantityUnit;
  final double? plannedWeightTons;
  final double? deliveredQuantity;
  final String? pickupAddress;
  final String? pickupCity;
  final double? pickupLat;
  final double? pickupLng;
  final String? deliveryAddress;
  final String? deliveryCity;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? etaAt;
  final String? otpCode;
  final bool otpRequired;
  final String? assignedAt;
  final String? scheduledDepartureAt;
  final TransportJob? job;
  final Truck? truck;
  final AppUser? driver;
  final ProofOfDelivery? proofOfDelivery;
  final String? createdAt;

  bool get canAssign => status == 'unassigned' || status == 'assigned';

  String? get nextStatus {
    const flow = AppConfig.tripStatuses;
    if (status == null || status == 'completed' || status == 'cancelled') {
      return null;
    }
    final index = flow.indexOf(status!);
    if (index < 0 || index >= flow.length - 1) {
      return null;
    }
    if (status == 'unassigned') {
      return null;
    }
    return flow[index + 1];
  }

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: asInt(json['id']) ?? 0,
      reference: asString(json['reference']),
      sequence: asInt(json['sequence']),
      status: asString(json['status']),
      plannedQuantity: asDouble(json['planned_quantity']),
      quantityUnit: asString(json['quantity_unit']),
      plannedWeightTons: asDouble(json['planned_weight_tons']),
      deliveredQuantity: asDouble(json['delivered_quantity']),
      pickupAddress: asString(json['pickup_address']),
      pickupCity: asString(json['pickup_city']),
      pickupLat: asDouble(json['pickup_lat']),
      pickupLng: asDouble(json['pickup_lng']),
      deliveryAddress: asString(json['delivery_address']),
      deliveryCity: asString(json['delivery_city']),
      deliveryLat: asDouble(json['delivery_lat']),
      deliveryLng: asDouble(json['delivery_lng']),
      etaAt: asString(json['eta_at']),
      otpCode: asString(json['otp_code']),
      otpRequired: asBool(json['otp_required']),
      assignedAt: asString(json['assigned_at']),
      scheduledDepartureAt: asString(json['scheduled_departure_at']),
      job: json['job'] is Map ? TransportJob.fromJson(asMap(json['job'])) : null,
      truck: json['truck'] is Map ? Truck.fromJson(asMap(json['truck'])) : null,
      driver: json['driver'] is Map ? AppUser.fromJson(asMap(json['driver'])) : null,
      proofOfDelivery: json['proof_of_delivery'] is Map
          ? ProofOfDelivery.fromJson(asMap(json['proof_of_delivery']))
          : null,
      createdAt: asString(json['created_at']),
    );
  }
}

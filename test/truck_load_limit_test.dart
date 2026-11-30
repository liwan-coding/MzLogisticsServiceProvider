import 'package:flutter_test/flutter_test.dart';
import 'package:mz_logistics_service_provider_app/shared/models/trip.dart';
import 'package:mz_logistics_service_provider_app/shared/models/truck.dart';

void main() {
  test('trip preserves pallet count and reads the backend payload in tons', () {
    final trip = Trip.fromJson({
      'id': 1,
      'quantity_unit': 'pallets',
      'planned_quantity': '100.00',
      'planned_weight_tons': 2,
    });
    const truck = Truck(id: 1, capacityTons: 25);

    expect(trip.quantityUnit, 'pallets');
    expect(trip.plannedQuantity, 100);
    expect(trip.plannedWeightTons, 2);
    expect(truck.canCarry(trip.plannedWeightTons!), isTrue);
    expect(Trip.fromJson({'planned_quantity': 100}).plannedWeightTons, isNull);
  });

  test('trip load defaults to 25 tons without exceeding capacity', () {
    const large = Truck(id: 1, capacityTons: 40);
    const small = Truck(id: 2, capacityTons: 12);
    const custom = Truck(id: 3, capacityTons: 40, tripLoadLimitTons: 30);

    expect(large.tripLoadTons, 25);
    expect(small.tripLoadTons, 12);
    expect(custom.tripLoadTons, 30);
    expect(large.canCarry(25), isTrue);
    expect(large.canCarry(26), isFalse);
  });
}

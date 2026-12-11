import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/truck_type.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_data.dart';

final catalogTruckTypesProvider = FutureProvider<List<TruckTypeOption>>((ref) async {
  final items = await ref.watch(truckTypeRepositoryProvider).catalog();
  return items.isEmpty ? sampleTruckTypes() : items;
});

final managedTruckTypesProvider = FutureProvider.autoDispose<List<TruckTypeOption>>((ref) async {
  final items = await ref.watch(truckTypeRepositoryProvider).all();
  return items.isEmpty ? sampleTruckTypes() : items;
});

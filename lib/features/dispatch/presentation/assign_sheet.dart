import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/job.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/utils/quantity_units.dart';
import '../../../shared/models/truck.dart';
import '../../../shared/models/user.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/icon_well.dart';
import '../../fleet/presentation/fleet_screen.dart';
import '../../jobs/presentation/jobs_screen.dart';
import '../../trips/presentation/trips_screen.dart';
import '../domain/dispatch_plan.dart';
import '../../../shared/samples/sample_data.dart';

final dispatchTrucksProvider = FutureProvider.autoDispose((ref) async {
  final page = await ref.watch(fleetRepositoryProvider).trucks(page: 1, perPage: 100);
  return page.isEmpty ? sampleTrucksPage() : page;
});

final dispatchDriversProvider = FutureProvider.autoDispose((ref) async {
  final page = await ref.watch(fleetRepositoryProvider).drivers(page: 1, perPage: 100);
  return page.isEmpty ? sampleDriversPage() : page;
});

Future<void> showAssignSheet(
  BuildContext context,
  WidgetRef ref, {
  Trip? trip,
  TransportJob? job,
}) async {
  var resolved = job;
  final jobId = job?.id ?? trip?.job?.id;
  if (jobId != null) {
    final quoted = resolved?.dispatchTruckCount ?? 1;
    if (resolved == null ||
        (resolved.quotation?.transportStartDate ?? '').isEmpty ||
        (resolved.shipment?.requiredDate ?? '').isEmpty ||
        resolved.quotation == null ||
        resolved.unassignedTrips.length < quoted) {
      try {
        resolved = await ref.read(jobRepositoryProvider).show(jobId);
      } on ApiException catch (error) {
        if (context.mounted) {
          showAppSnack(context, error.message);
        }
        return;
      }
    }
  }

  if (!context.mounted) {
    return;
  }

  if (resolved == null && trip == null) {
    return;
  }

  final plan = resolved != null
      ? DispatchPlan.fromJob(resolved, focus: trip)
      : DispatchPlan.fromTrip(trip!);
  if (plan.trips.isEmpty) {
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    showDragHandle: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) => AssignTripSheet(plan: plan),
  );
}

class AssignTripSheet extends ConsumerStatefulWidget {
  const AssignTripSheet({super.key, required this.plan});

  final DispatchPlan plan;

  @override
  ConsumerState<AssignTripSheet> createState() => _AssignTripSheetState();
}

class _AssignTripSheetState extends ConsumerState<AssignTripSheet> {
  late List<int?> _truckIds;
  late List<int?> _driverIds;
  late List<DateTime?> _departureDates;
  late List<TimeOfDay?> _departureTimes;
  String? _error;
  var _loading = false;

  DispatchPlan get _plan => widget.plan;

  @override
  void initState() {
    super.initState();
    _truckIds = List<int?>.filled(_plan.trips.length, null);
    _driverIds = List<int?>.filled(_plan.trips.length, null);
    _departureDates = [
      for (final trip in _plan.trips) _dateFromTrip(trip),
    ];
    _departureTimes = [
      for (final trip in _plan.trips) _timeFromRaw(trip.scheduledDepartureAt),
    ];
  }

  bool get _ready {
    for (var index = 0; index < _plan.trips.length; index++) {
      if (_truckIds[index] == null ||
          _driverIds[index] == null ||
          _departureDates[index] == null ||
          _departureTimes[index] == null) {
        return false;
      }
    }
    return _error == null && !_loading;
  }

  @override
  Widget build(BuildContext context) {
    final trucks = ref.watch(dispatchTrucksProvider);
    final drivers = ref.watch(dispatchDriversProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final quotedType = _plan.truckType;
    final quotedCapacity = _plan.truckCapacityTons;

    final sheetHeight =
        MediaQuery.sizeOf(context).height *
        (MediaQuery.sizeOf(context).width < 600 ? 0.88 : 0.75);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconWell(
                  icon: Icons.assignment_ind_outlined,
                  tone: IconTone.warning,
                  size: IconWellSize.md,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('dispatch.queue'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _plan.job?.reference ??
                            _plan.trips.first.reference ??
                            '',
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('dispatch.fleetPlan', {
                      'count': '${_plan.quotedTruckCount}',
                      'needed': '${_plan.trips.length}',
                    }),
                    style: const TextStyle(height: 1.45),
                  ),
                  if (quotedType != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      context.tr('dispatch.fleetPlanType', {
                        'type': context.l10n.truckType(
                          quotedType,
                          label: _plan.truckTypeLabel,
                        ),
                        'capacity': Formatters.number(
                          quotedCapacity,
                          locale: locale,
                        ),
                      }),
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (_plan.trips.any((trip) => (_plan.serviceDateFor(trip) ?? '').isNotEmpty)) ...[
                    const SizedBox(height: 6),
                    Text(
                      context.tr('dispatch.departureHint'),
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: trucks.when(
                loading: () => const LoadingState(),
                error: (_, _) => Text(context.tr('common.error')),
                data: (truckPage) {
                  return drivers.when(
                    loading: () => const LoadingState(),
                    error: (_, _) => Text(context.tr('common.error')),
                    data: (driverPage) {
                      return ListView.separated(
                        itemCount: _plan.trips.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final trip = _plan.trips[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const IconWell(
                                      icon: Icons.fire_truck_outlined,
                                      tone: IconTone.teal,
                                      size: IconWellSize.sm,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            context.tr('dispatch.slotTitle', {
                                              'n': '${index + 1}',
                                              'trip': trip.reference ?? '',
                                            }),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            QuantityUnits.tripLoadLabel(
                                              context,
                                              quantity: trip.plannedQuantity,
                                              unit: trip.quantityUnit,
                                              weightTons: trip.plannedWeightTons,
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                AppDropdown<int>(
                                  key: ValueKey(
                                    'dispatch-truck-$index-${_truckIds[index]}',
                                  ),
                                  label: context.tr('dispatch.selectTruck'),
                                  value: _truckIds[index],
                                  required: true,
                                  items: [
                                    for (final truck in truckPage.items)
                                      DropdownMenuItem(
                                        value: truck.id,
                                        child: Text(
                                          _truckLabel(
                                            context,
                                            truck,
                                            trip,
                                            quotedType,
                                          ),
                                        ),
                                      ),
                                  ],
                                  onChanged: (value) => setState(() {
                                    _truckIds[index] = value;
                                    _error = _validate(
                                      truckPage.items,
                                      driverPage.items,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 12),
                                AppDropdown<int>(
                                  key: ValueKey(
                                    'dispatch-driver-$index-${_driverIds[index]}',
                                  ),
                                  label: context.tr('dispatch.selectDriver'),
                                  value: _driverIds[index],
                                  required: true,
                                  items: [
                                    for (final driver in driverPage.items)
                                      DropdownMenuItem(
                                        value: driver.id,
                                        child: Text(
                                          _driverLabel(context, driver),
                                        ),
                                      ),
                                  ],
                                  onChanged: (value) => setState(() {
                                    _driverIds[index] = value;
                                    _error = _validate(
                                      truckPage.items,
                                      driverPage.items,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 12),
                                _DepartureTimeField(
                                  label: context.tr('dispatch.departureDate'),
                                  icon: Icons.calendar_today_outlined,
                                  value: _departureDates[index] == null
                                      ? null
                                      : _calendarDateLabel(
                                          _datePayload(_departureDates[index]!),
                                          locale,
                                        ),
                                  placeholder: context.tr('dispatch.departureDate'),
                                  onTap: () => _pickDepartureDate(
                                    index,
                                    truckPage.items,
                                    driverPage.items,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _DepartureTimeField(
                                  label: context.tr('dispatch.departureTime'),
                                  value: _departureTimes[index] == null
                                      ? null
                                      : _clockLabel(
                                          _departureTimes[index]!,
                                          locale,
                                        ),
                                  placeholder: context.tr(
                                    'dispatch.chooseTime',
                                  ),
                                  onTap: () => _pickDepartureTime(
                                    index,
                                    truckPage.items,
                                    driverPage.items,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppButton(
              label: _plan.isMulti
                  ? context.tr('dispatch.assignAll', {
                      'count': '${_plan.trips.length}',
                    })
                  : context.tr('common.assign'),
              amber: true,
              icon: Icons.assignment_turned_in_outlined,
              expanded: true,
              loading: _loading,
              onPressed: _ready
                  ? () => _assign(
                      trucks.asData?.value.items ?? const [],
                      drivers.asData?.value.items ?? const [],
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  String _truckLabel(
    BuildContext context,
    Truck truck,
    Trip trip,
    String? quotedType,
  ) {
    final plannedWeight = trip.plannedWeightTons;
    final tons = context.tr('common.tons');
    final limit = Formatters.number(truck.tripLoadTons);
    final capacity = Formatters.number(truck.capacityTons);
    final load = (truck.capacityTons ?? 0) > truck.tripLoadTons + 0.01
        ? '$limit / $capacity $tons'
        : '$limit $tons';
    final base =
        '${truck.plateNumber ?? ''} · ${context.l10n.truckType(truck.type, label: truck.typeLabel)} · $load';
    final currentTruck = trip.truck?.id == truck.id;
    if (truck.isUnavailable ||
        (!currentTruck && truck.isBusy) ||
        (plannedWeight != null && !truck.canCarry(plannedWeight))) {
      return '$base (${context.tr('common.unavailable')})';
    }
    if (quotedType != null && truck.type != null && truck.type != quotedType) {
      return '$base (${context.tr('dispatch.typeMismatch')})';
    }
    return base;
  }

  String _driverLabel(BuildContext context, AppUser driver) {
    final status = driver.driverProfile?.status;
    final label = driver.name ?? '';
    if (status != null && status != 'available') {
      return '$label (${context.l10n.status(status)})';
    }
    return label;
  }

  String? _validate(List<Truck> trucks, List<AppUser> drivers) {
    final selectedTrucks = <int>{};
    final selectedDrivers = <int>{};

    for (var index = 0; index < _plan.trips.length; index++) {
      final trip = _plan.trips[index];
      if (!trip.canAssign) {
        return context.tr('dispatch.invalidState');
      }

      final chosen = _departureDates[index];
      if (chosen == null) {
        return context.tr('dispatch.startDateMissing');
      }

      final departure = _departureTimes[index];
      if (departure != null && !_departureIsFuture(_datePayload(chosen), departure)) {
        return context.tr('dispatch.departurePast');
      }

      final truckId = _truckIds[index];
      final driverId = _driverIds[index];
      if (truckId != null) {
        if (!selectedTrucks.add(truckId)) {
          return context.tr('dispatch.duplicateTruck');
        }
        final truck = trucks.where((item) => item.id == truckId).firstOrNull;
        if (truck != null) {
          final currentTruck = trip.truck?.id == truck.id;
          if (truck.isUnavailable || (!currentTruck && truck.isBusy)) {
            return context.tr('dispatch.truckUnavailable');
          }
          final plannedWeight = trip.plannedWeightTons;
          if (plannedWeight != null && !truck.canCarry(plannedWeight)) {
            return context.tr('dispatch.overCapacity');
          }
        }
      }
      if (driverId != null) {
        if (!selectedDrivers.add(driverId)) {
          return context.tr('dispatch.duplicateDriver');
        }
        final driver = drivers.where((item) => item.id == driverId).firstOrNull;
        if (driver != null) {
          final currentDriver = trip.driver?.id == driver.id;
          if (!currentDriver &&
              ((driver.driverProfile?.isInactive ?? false) ||
                  (driver.driverProfile?.isOnTrip ?? false))) {
            return context.tr('dispatch.driverUnavailable');
          }
        }
      }
    }
    return null;
  }

  Future<void> _assign(List<Truck> trucks, List<AppUser> drivers) async {
    final error = _validate(trucks, drivers);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _loading = true);
    try {
      for (var index = 0; index < _plan.trips.length; index++) {
        await ref
            .read(tripRepositoryProvider)
            .assign(
              _plan.trips[index].id,
              truckId: _truckIds[index]!,
              driverId: _driverIds[index]!,
              departureTime: _clockValue(_departureTimes[index]!),
              departureDate: _datePayload(_departureDates[index]!),
            );
      }
      ref.invalidate(unassignedTripsProvider);
      ref.invalidate(tripsProvider);
      ref.invalidate(jobsProvider);
      ref.invalidate(dispatchTrucksProvider);
      ref.invalidate(dispatchDriversProvider);
      ref.invalidate(fleetTrucksProvider);
      ref.invalidate(fleetDriversProvider);
      final jobId = _plan.job?.id ?? _plan.trips.first.job?.id;
      if (jobId != null) {
        ref.invalidate(jobDetailProvider(jobId));
      }
      for (final trip in _plan.trips) {
        ref.invalidate(tripDetailProvider(trip.id));
      }
      if (mounted) {
        Navigator.of(context).pop();
        showAppSnack(
          context,
          _plan.isMulti
              ? context.tr('dispatch.assignSuccessMany', {
                  'count': '${_plan.trips.length}',
                })
              : context.tr('dispatch.assignSuccess'),
        );
      }
    } on ApiException catch (error) {
      setState(
        () => _error = error.firstFieldError('departure_date') ??
            error.firstFieldError('departure_time') ??
            error.message,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  DateTime? _dateFromTrip(Trip trip) {
    final scheduled = DateTime.tryParse(trip.scheduledDepartureAt ?? '');
    if (scheduled != null) {
      return DateUtils.dateOnly(scheduled.toLocal());
    }
    return _parseServiceDate(_plan.serviceDateFor(trip));
  }

  Future<void> _pickDepartureDate(
    int index,
    List<Truck> trucks,
    List<AppUser> drivers,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _departureDates[index];
    final initial = current == null || current.isBefore(today) ? today : current;
    final picked = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _departureDates[index] = DateUtils.dateOnly(picked);
      _error = _validate(trucks, drivers);
    });
  }

  Future<void> _pickDepartureTime(
    int index,
    List<Truck> trucks,
    List<AppUser> drivers,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _departureTimes[index] ?? const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _departureTimes[index] = picked;
      _error = _validate(trucks, drivers);
    });
  }
}

TimeOfDay? _timeFromRaw(String? raw) {
  final parsed = DateTime.tryParse(raw ?? '');
  if (parsed == null) {
    return null;
  }
  final local = parsed.toLocal();
  return TimeOfDay(hour: local.hour, minute: local.minute);
}

DateTime? _parseServiceDate(String? raw) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw ?? '');
  if (match == null) {
    return null;
  }
  return DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

String _datePayload(DateTime date) {
  final local = DateUtils.dateOnly(date);
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String _clockValue(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _clockLabel(TimeOfDay time, String locale) {
  return latinDigits(
    DateFormat.Hm(locale).format(DateTime(2020, 1, 1, time.hour, time.minute)),
  );
}

String _calendarDateLabel(String raw, String locale) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  if (match == null) {
    return raw;
  }
  final date = DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  return latinDigits(DateFormat.yMMMd(locale).format(date));
}

bool _departureIsFuture(String requiredDate, TimeOfDay time) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(requiredDate);
  if (match == null) {
    return false;
  }
  final scheduled = DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
    time.hour,
    time.minute,
  );
  return scheduled.isAfter(DateTime.now());
}

class _DepartureTimeField extends StatelessWidget {
  const _DepartureTimeField({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.helper,
    this.icon = Icons.schedule_outlined,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final String? helper;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final missing = value == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600, height: 1.4),
        ),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '$label. ${value ?? placeholder}',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(
                suffixIcon: Icon(icon),
                helperText: helper ?? context.tr('common.required'),
                helperMaxLines: 2,
                helperStyle: const TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: AppColors.muted,
                ),
              ),
              child: Text(
                value ?? placeholder,
                style: TextStyle(
                  color: missing ? AppColors.muted : AppColors.ink,
                  fontWeight: missing ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

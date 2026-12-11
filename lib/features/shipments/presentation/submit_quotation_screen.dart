import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/models/quotation.dart';
import '../../../shared/models/shipment.dart';
import '../../../shared/models/truck.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/utils/quantity_units.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/section_card.dart';
import '../../quotations/presentation/quotations_screen.dart';
import '../../quotations/presentation/widgets/quotation_billing_preview.dart';
import '../../truck_types/presentation/truck_type_providers.dart';
import '../domain/quote_transport_planner.dart';
import 'shipment_detail_screen.dart';
import 'widgets/shipment_request_summary.dart';
import '../../../shared/samples/sample_data.dart';

final quoteFleetTrucksProvider = FutureProvider.autoDispose((ref) async {
  final page = await ref.watch(fleetRepositoryProvider).trucks(page: 1, perPage: 100);
  return page.isEmpty ? sampleTrucksPage() : page;
});

class SubmitQuotationScreen extends ConsumerStatefulWidget {
  const SubmitQuotationScreen({super.key, required this.shipmentId});

  final int shipmentId;

  @override
  ConsumerState<SubmitQuotationScreen> createState() => _SubmitQuotationScreenState();
}

class _SubmitQuotationScreenState extends ConsumerState<SubmitQuotationScreen> {
  final _formKey = GlobalKey<FormState>();
  String _pricingBasis = 'trip';
  final _price = TextEditingController();
  final _truckCount = TextEditingController(text: '1');
  final _capacity = TextEditingController();
  final _tripCount = TextEditingController(text: '1');
  final _qtyPerTrip = TextEditingController();
  final _duration = TextEditingController(text: '1');
  final _extra = TextEditingController();
  final _conditions = TextEditingController();
  String? _truckType;
  var _loading = false;
  var _qtyTouched = false;
  var _capacityTouched = false;
  var _trucksTouched = false;
  var _tripsTouched = false;
  var _durationTouched = false;
  DateTime? _transportStart;
  var _startTouched = false;
  String? _appliedPlanKey;
  Shipment? _shipment;

  void _setControllerText(TextEditingController controller, String value) {
    if (controller.text == value) {
      return;
    }
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  int _neededTripCount(Shipment? shipment) {
    final quantity = shipment?.quantity ?? 0;
    final perTrip = _qtyPerTripValue > 0 ? _qtyPerTripValue : quantity;
    if (quantity <= 0 || perTrip <= 0) {
      return _plannedTrucks;
    }
    return math.max(_plannedTrucks, (quantity / perTrip).ceil());
  }

  void _syncTripsToPlan() {
    final trucks = _plannedTrucks;
    final trips = int.tryParse(_tripCount.text.trim()) ?? 0;
    final needed = _neededTripCount(_shipment);
    if (trucks > trips || trips > math.max(needed, trucks) * 2) {
      _setControllerText(_tripCount, '$trucks');
    }
  }

  int get _plannedTrucks {
    final trucks = int.tryParse(_truckCount.text.trim()) ?? 1;
    return trucks < 1 ? 1 : trucks;
  }

  int get _plannedTrips {
    final trips = int.tryParse(_tripCount.text.trim()) ?? 1;
    return _plannedTrucks > trips ? _plannedTrucks : trips;
  }

  double get _qtyPerTripValue => double.tryParse(_qtyPerTrip.text.trim()) ?? 0;

  double _quotedTotal(int trips, double? weightTons) {
    final unit = double.tryParse(_price.text.trim()) ?? 0;
    if (_pricingBasis == 'ton') {
      final weight = weightTons ?? 0;
      if (unit <= 0 || weight <= 0) {
        return 0;
      }
      return ((unit * weight) * 1000).round() / 1000;
    }
    final count = trips < 1 ? 1 : trips;
    return ((unit * count) * 1000).round() / 1000;
  }

  double get _additionalCosts {
    final value = double.tryParse(_extra.text.trim()) ?? 0;
    if (value <= 0) {
      return 0;
    }
    return (value * 1000).round() / 1000;
  }

  double _payableTotal(int trips, double? weightTons) {
    return ((_quotedTotal(trips, weightTons) + _additionalCosts) * 1000).round() / 1000;
  }

  double get _capacityValue => double.tryParse(_capacity.text.trim()) ?? 0;

  @override
  void dispose() {
    _price.dispose();
    _truckCount.dispose();
    _capacity.dispose();
    _tripCount.dispose();
    _qtyPerTrip.dispose();
    _duration.dispose();
    _extra.dispose();
    _conditions.dispose();
    super.dispose();
  }

  String _formatInput(num value) {
    if (value <= 0) {
      return '';
    }
    final rounded = (value * 100).round() / 100;
    if (rounded == rounded.roundToDouble()) {
      return '${rounded.round()}';
    }
    return rounded.toStringAsFixed(2);
  }

  List<double> _fleetCapacities(List<Truck> trucks) {
    return trucks
        .where((item) => item.type == _truckType && !item.isUnavailable)
        .map((item) => item.tripLoadTons)
        .where((capacity) => capacity > 0)
        .toList();
  }

  String _planSourceKey(Shipment shipment, List<Truck> trucks) {
    return '${shipment.id}|${_truckType ?? ''}|${_fleetCapacities(trucks).join(',')}';
  }

  QuoteTransportSuggestion? _suggestionOf(Shipment shipment, List<Truck> trucks) {
    return QuoteTransportPlanner.suggest(
      quantity: shipment.quantity ?? 0,
      weightTons: shipment.weightTons ?? 0,
      quantityUnit: shipment.quantityUnit,
      fleetCapacities: _fleetCapacities(trucks),
      manualCapacityTons: _capacityTouched ? _capacityValue : null,
    );
  }

  void _writeSuggestion(QuoteTransportSuggestion suggestion, {required bool force}) {
    if (force || !_capacityTouched) {
      _setControllerText(_capacity, _formatInput(suggestion.capacityTons));
    }
    if (force || !_trucksTouched) {
      _setControllerText(_truckCount, '${suggestion.truckCount}');
    }
    if (force || !_tripsTouched) {
      _setControllerText(_tripCount, '${suggestion.tripCount}');
    }
    if (force || !_qtyTouched) {
      _setControllerText(_qtyPerTrip, _formatInput(suggestion.quantityPerTrip));
    }
    if (force || !_durationTouched) {
      _setControllerText(_duration, '${suggestion.durationDays}');
    }
  }

  void _scheduleAutoPlan(Shipment shipment, List<Truck> trucks) {
    if (_truckType == null || _truckType!.isEmpty) {
      return;
    }
    final key = _planSourceKey(shipment, trucks);
    if (key == _appliedPlanKey) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _applyAutoPlan(shipment, trucks);
    });
  }

  void _applyAutoPlan(Shipment shipment, List<Truck> trucks) {
    final key = _planSourceKey(shipment, trucks);
    if (key == _appliedPlanKey) {
      return;
    }
    _appliedPlanKey = key;
    final suggestion = _suggestionOf(shipment, trucks);
    if (suggestion == null) {
      setState(() {});
      return;
    }
    _writeSuggestion(suggestion, force: false);
    setState(() {});
  }

  void _applySuggestionNow(Shipment shipment, List<Truck> trucks) {
    final suggestion = _suggestionOf(shipment, trucks);
    if (suggestion == null) {
      return;
    }
    _trucksTouched = false;
    _tripsTouched = false;
    _qtyTouched = false;
    _capacityTouched = false;
    _durationTouched = false;
    _writeSuggestion(suggestion, force: true);
    setState(() {});
  }

  void _splitQuantityAcrossTrips() {
    if (_qtyTouched) {
      return;
    }
    final quantity = _shipment?.quantity ?? 0;
    final trips = _plannedTrips;
    if (quantity <= 0 || trips <= 0) {
      return;
    }
    _setControllerText(_qtyPerTrip, _formatInput(QuoteTransportPlanner.splitQuantity(quantity, trips)));
  }

  void _onPlanChanged({bool fromTrucks = false, bool fromTrips = false}) {
    if (fromTrucks) {
      _trucksTouched = true;
      if (!_tripsTouched) {
        final shipment = _shipment;
        final capacity = _capacityValue;
        final loads = shipment == null || capacity <= 0
            ? _plannedTrucks
            : QuoteTransportPlanner.loadsNeeded(
                quantity: shipment.quantity ?? 0,
                weightTons: shipment.weightTons ?? 0,
                quantityUnit: shipment.quantityUnit,
                capacityTons: capacity,
              );
        _setControllerText(_tripCount, '${math.max(_plannedTrucks, loads)}');
      } else {
        _syncTripsToPlan();
      }
    }
    if (fromTrips) {
      _tripsTouched = true;
      _syncTripsToPlan();
    }
    _splitQuantityAcrossTrips();
    setState(() {});
  }

  double _loadWeightPerTrip(Shipment shipment) {
    final quantity = shipment.quantity ?? 0;
    final weight = shipment.weightTons ?? 0;
    if (quantity > 0 && _qtyPerTripValue > 0) {
      return weight * (_qtyPerTripValue / quantity);
    }
    return _plannedTrips == 0 ? 0 : weight / _plannedTrips;
  }

  _QuotePlan _planOf(Shipment shipment, List<Truck> trucks, QuoteTransportSuggestion? suggestion) {
    final trips = _plannedTrips;
    final requiredQty = shipment.quantity ?? 0;
    final plannedQty = _qtyPerTripValue * trips;
    final weightPerTrip = _loadWeightPerTrip(shipment);
    final ofType = trucks.where((item) => item.type == _truckType && !item.isUnavailable).toList();
    final maxCapacity = ofType.fold<double>(0, (max, item) {
      final capacity = item.tripLoadTons;
      return capacity > max ? capacity : max;
    });
    return _QuotePlan(
      requiredQuantity: requiredQty,
      plannedQuantity: plannedQty,
      weightPerTrip: weightPerTrip,
      capacity: _capacityValue,
      truckCount: _plannedTrucks,
      tripCount: trips,
      fleetCount: ofType.length,
      fleetMaxCapacity: maxCapacity,
      neededTrips: _neededTripCount(shipment),
      unit: shipment.quantityUnit,
      suggestion: suggestion,
    );
  }

  void _openRequest() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/shipments/${widget.shipmentId}');
  }

  Future<void> _submit(_QuotePlan plan) async {
    if (!ref.read(sessionProvider).canOperate) {
      return;
    }
    if (!_formKey.currentState!.validate() || _loading) {
      return;
    }
    final truckType = _truckType;
    final shipment = _shipment;
    if (truckType == null || truckType.isEmpty || shipment == null) {
      return;
    }
    if (!plan.covers || plan.overshoot) {
      showAppSnack(context, context.tr('quotations.submitBlocked'));
      return;
    }
    if (!plan.capacityOk) {
      showAppSnack(context, context.tr('quotations.submitBlockedCapacity'));
      return;
    }
    if (_pricingBasis == 'ton' && (shipment.weightTons ?? 0) <= 0) {
      showAppSnack(context, context.tr('quotations.perTonUnavailable'));
      return;
    }
    _syncTripsToPlan();
    setState(() => _loading = true);
    try {
      await ref.read(quotationRepositoryProvider).submit(
            widget.shipmentId,
            QuotationDraft(
              pricePerTrip: _pricingBasis == 'ton' ? null : double.parse(_price.text),
              pricePerTon: _pricingBasis == 'ton' ? double.parse(_price.text) : null,
              truckCount: int.parse(_truckCount.text),
              truckType: truckType,
              truckCapacityTons: double.parse(_capacity.text),
              tripCount: int.parse(_tripCount.text),
              quantityPerTrip: double.parse(_qtyPerTrip.text),
              durationDays: int.parse(_duration.text),
              transportStartDate: _datePayload(_resolvedStart(shipment)),
              additionalCosts: double.tryParse(_extra.text),
              conditions: _conditions.text.trim(),
            ),
          );
      ref.invalidate(quotationsProvider);
      ref.invalidate(shipmentDetailProvider(widget.shipmentId));
      if (mounted) {
        showAppSnack(context, context.tr('quotations.submitted'));
        context.go('/quotations');
      }
    } on ApiException catch (error) {
      if (mounted) {
        showAppSnack(context, error.message == 'network' ? context.tr('common.networkError') : error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(sessionProvider).canOperate) {
      return const AppPage(child: PendingReviewBanner());
    }
    return AppPage(
      child: AsyncBody(
        value: ref.watch(shipmentDetailProvider(widget.shipmentId)),
        onRetry: () => ref.invalidate(shipmentDetailProvider(widget.shipmentId)),
        builder: (shipment) {
          _shipment = shipment;
          final trucks = ref.watch(quoteFleetTrucksProvider).maybeWhen(
                data: (page) => page.items,
                orElse: () => const <Truck>[],
              );
          _scheduleAutoPlan(shipment, trucks);
          final suggestion = _suggestionOf(shipment, trucks);
          final plan = _planOf(shipment, trucks, suggestion);
          final summary = ShipmentRequestSummary(shipment: shipment);
          final form = _quoteForm(shipment, plan, trucks);
          final subtitle = shipment.reference?.trim();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: context.tr('quotations.submitTitle'),
                subtitle: subtitle == null || subtitle.isEmpty ? null : subtitle,
                actions: [
                  AppButton(
                    label: context.tr('quotations.backToRequest'),
                    outlined: true,
                    icon: Icons.arrow_back,
                    onPressed: _openRequest,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('quotations.submitSubtitle'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 920;
                  if (!twoCol) {
                    return Column(
                      children: [
                        summary,
                        const SizedBox(height: 16),
                        form,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: summary),
                      const SizedBox(width: 20),
                      Expanded(flex: 7, child: form),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _quoteForm(Shipment shipment, _QuotePlan plan, List<Truck> trucks) {
    final unit = QuantityUnits.label(context, shipment.quantityUnit);
    return Form(
      key: _formKey,
      child: Column(
        children: [
          SectionCard(
            title: context.tr('quotations.planSection'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _typeDropdown(context, shipment),
                const SizedBox(height: 8),
                _FleetHint(
                  plan: plan,
                  locale: Localizations.localeOf(context).languageCode,
                  onApply: plan.suggestion == null ? null : () => _applySuggestionNow(shipment, trucks),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: context.tr('quotations.truckCapacity'),
                  controller: _capacity,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) => AppValidators.positiveNumber(value, context.tr('validation.positive')),
                  onChanged: (_) {
                    _capacityTouched = true;
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('quotations.truckCount'),
                  controller: _truckCount,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  validator: (value) => AppValidators.positiveInt(value, context.tr('validation.positive')),
                  onChanged: (_) => _onPlanChanged(fromTrucks: true),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('quotations.truckCountHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: context.tr('quotations.tripCount'),
                  controller: _tripCount,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  validator: (value) => AppValidators.positiveInt(value, context.tr('validation.positive')),
                  onChanged: (_) => _onPlanChanged(fromTrips: true),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: '${context.tr('quotations.quantityPerTrip')} ($unit)',
                  controller: _qtyPerTrip,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) => AppValidators.positiveNumber(value, context.tr('validation.positive')),
                  onChanged: (_) {
                    _qtyTouched = true;
                    setState(() {});
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('quotations.qtyPerTripHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 16),
                _PlanStatus(plan: plan),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: context.tr('quotations.priceSection'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _pricingChoice(context, shipment),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr(_pricingBasis == 'ton' ? 'quotations.pricePerTon' : 'quotations.pricePerTrip'),
                  controller: _price,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) => AppValidators.positiveNumber(value, context.tr('validation.positive')),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(_pricingBasis == 'ton' ? 'quotations.pricePerTonHint' : 'quotations.pricePerTripHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                ),
                if ((double.tryParse(_price.text.trim()) ?? 0) > 0 && _quotedTotal(plan.tripCount, shipment.weightTons) > 0) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _pricingBasis == 'ton'
                          ? context.tr('quotations.calculatedTonTotal', {
                              'amount': Formatters.money(
                                _quotedTotal(plan.tripCount, shipment.weightTons),
                                locale: Localizations.localeOf(context).languageCode,
                              ),
                              'weight': Formatters.number(shipment.weightTons, locale: Localizations.localeOf(context).languageCode),
                            })
                          : context.tr('quotations.calculatedTotal', {
                              'amount': Formatters.money(
                                _quotedTotal(plan.tripCount, shipment.weightTons),
                                locale: Localizations.localeOf(context).languageCode,
                              ),
                              'count': '${plan.tripCount}',
                            }),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('quotations.additionalCosts'),
                  controller: _extra,
                  showRequiredHint: false,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
                if (_additionalCosts > 0 && _payableTotal(plan.tripCount, shipment.weightTons) > 0) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      context.tr('quotations.payableTotal', {
                        'amount': Formatters.money(
                          _payableTotal(plan.tripCount, shipment.weightTons),
                          locale: Localizations.localeOf(context).languageCode,
                        ),
                        'extra': Formatters.money(
                          _additionalCosts,
                          locale: Localizations.localeOf(context).languageCode,
                        ),
                      }),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                QuotationBillingPreview(
                  shipment: shipment,
                  totalPrice: _payableTotal(plan.tripCount, shipment.weightTons),
                  tripCount: plan.tripCount,
                  pricingBasis: _pricingBasis,
                  unitPrice: double.tryParse(_price.text.trim()),
                  weightTons: shipment.weightTons,
                ),
                const SizedBox(height: 12),
                _startDateField(context, shipment),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('quotations.durationDays'),
                  controller: _duration,
                  required: true,
                  showRequiredHint: false,
                  keyboardType: TextInputType.number,
                  validator: (value) => AppValidators.positiveInt(value, context.tr('validation.positive')),
                  onChanged: (_) {
                    _durationTouched = true;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: context.tr('quotations.conditions'),
                  controller: _conditions,
                  maxLines: 4,
                  showRequiredHint: false,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: context.tr('common.submit'),
                  onPressed: _loading ? null : () => _submit(plan),
                  loading: _loading,
                  expanded: true,
                  amber: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pricingChoice(BuildContext context, Shipment shipment) {
    final canPricePerTon = (shipment.weightTons ?? 0) > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('quotations.pricingBasis'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(context.tr('quotations.perTrip')),
              selected: _pricingBasis == 'trip',
              onSelected: (_) => setState(() => _pricingBasis = 'trip'),
            ),
            ChoiceChip(
              label: Text(context.tr('quotations.perTon')),
              selected: _pricingBasis == 'ton',
              onSelected: canPricePerTon ? (_) => setState(() => _pricingBasis = 'ton') : null,
            ),
          ],
        ),
        if (!canPricePerTon) ...[
          const SizedBox(height: 8),
          Text(
            context.tr('quotations.perTonUnavailable'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  height: 1.45,
                ),
          ),
        ],
      ],
    );
  }

  Widget _typeDropdown(BuildContext context, Shipment shipment) {
    final catalog = ref.watch(catalogTruckTypesProvider);
    return catalog.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => Text(context.tr('common.error')),
      data: (types) {
        final requested = shipment.truckType;
        final hasRequested = requested != null && requested.isNotEmpty;
        final hasCurrent = _truckType != null &&
            _truckType!.isNotEmpty &&
            (types.any((item) => item.code == _truckType) || _truckType == requested);
        final value = hasCurrent
            ? _truckType
            : hasRequested
                ? requested
                : types.firstOrNull?.code;
        if (value != null && value != _truckType) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _selectTruckType(value);
            }
          });
        }
        return AppDropdown<String>(
          label: context.tr('quotations.truckType'),
          value: value,
          required: true,
          items: [
            if (hasRequested && types.every((item) => item.code != requested))
              DropdownMenuItem(
                value: requested,
                child: Text(shipment.truckTypeLabel ?? requested),
              ),
            for (final type in types)
              DropdownMenuItem(value: type.code, child: Text(type.displayName(context.l10n.isRtl))),
          ],
          onChanged: (selected) => _selectTruckType(selected ?? _truckType),
        );
      },
    );
  }

  DateTime _defaultStart(Shipment shipment) {
    final today = DateUtils.dateOnly(DateTime.now());
    final parsed = DateTime.tryParse(shipment.requiredDate ?? '');
    if (parsed == null) {
      return today;
    }
    final required = DateUtils.dateOnly(parsed.toLocal());
    return required.isBefore(today) ? today : required;
  }

  DateTime _resolvedStart(Shipment shipment) {
    if (_startTouched && _transportStart != null) {
      return DateUtils.dateOnly(_transportStart!);
    }
    return _defaultStart(shipment);
  }

  String _datePayload(DateTime date) {
    final local = DateUtils.dateOnly(date);
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  Future<void> _pickStartDate(Shipment shipment) async {
    final earliest = _defaultStart(shipment);
    final current = _resolvedStart(shipment);
    final selected = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: current.isBefore(earliest) ? earliest : current,
      firstDate: earliest,
      lastDate: DateTime(earliest.year + 2, earliest.month, earliest.day),
    );
    if (selected == null) {
      return;
    }
    setState(() {
      _startTouched = true;
      _transportStart = DateUtils.dateOnly(selected);
    });
  }

  Widget _startDateField(BuildContext context, Shipment shipment) {
    final locale = Localizations.localeOf(context).languageCode;
    final value = Formatters.date(_datePayload(_resolvedStart(shipment)), locale: locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: '${context.tr('quotations.transportStartDate')}. $value',
          child: InkWell(
            onTap: _loading ? null : () => _pickStartDate(shipment),
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: context.tr('quotations.transportStartDate'),
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('quotations.transportStartHint'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                height: 1.45,
              ),
        ),
      ],
    );
  }

  void _selectTruckType(String? type) {
    if (type == null || type == _truckType) {
      return;
    }
    setState(() {
      _truckType = type;
      _appliedPlanKey = null;
      _trucksTouched = false;
      _tripsTouched = false;
      _qtyTouched = false;
      _capacityTouched = false;
      _durationTouched = false;
    });
  }
}

class _QuotePlan {
  const _QuotePlan({
    required this.requiredQuantity,
    required this.plannedQuantity,
    required this.weightPerTrip,
    required this.capacity,
    required this.truckCount,
    required this.tripCount,
    required this.fleetCount,
    required this.fleetMaxCapacity,
    required this.neededTrips,
    this.unit,
    this.suggestion,
  });

  final double requiredQuantity;
  final double plannedQuantity;
  final double weightPerTrip;
  final double capacity;
  final int truckCount;
  final int tripCount;
  final int fleetCount;
  final double fleetMaxCapacity;
  final int neededTrips;
  final String? unit;
  final QuoteTransportSuggestion? suggestion;

  bool get covers => plannedQuantity + 0.0001 >= requiredQuantity && requiredQuantity > 0;

  bool get overshoot {
    if (requiredQuantity <= 0 || plannedQuantity <= requiredQuantity + 0.0001) {
      return false;
    }
    final qtyPerTrip = tripCount <= 0 ? plannedQuantity : plannedQuantity / tripCount;
    final extra = plannedQuantity - requiredQuantity;
    return extra + 0.0001 >= qtyPerTrip * 0.5 && plannedQuantity > requiredQuantity * 1.05;
  }

  bool get capacityOk => weightPerTrip <= 0 || capacity + 0.0001 >= weightPerTrip;

  bool get fleetOk => fleetCount == 0 || truckCount <= fleetCount;

  bool get followsSuggestion {
    final suggested = suggestion;
    if (suggested == null) {
      return true;
    }
    return suggested.matches(
      truckCount: truckCount,
      tripCount: tripCount,
      capacityTons: capacity,
      quantityPerTrip: tripCount <= 0 ? plannedQuantity : plannedQuantity / tripCount,
    );
  }

  _PlanTone get tone {
    if (!covers || overshoot) {
      return _PlanTone.danger;
    }
    if (!capacityOk || !fleetOk) {
      return _PlanTone.warning;
    }
    return _PlanTone.ok;
  }
}

enum _PlanTone { ok, warning, danger }

class _FleetHint extends StatelessWidget {
  const _FleetHint({required this.plan, required this.locale, this.onApply});

  final _QuotePlan plan;
  final String locale;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final suggestion = plan.suggestion;
    final unit = QuantityUnits.label(context, plan.unit);
    final hint = plan.fleetCount == 0
        ? context.tr('quotations.fleetHintNone')
        : context.tr('quotations.fleetHint', {
            'count': '${plan.fleetCount}',
            'capacity': Formatters.number(plan.fleetMaxCapacity, locale: locale),
          });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hint,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted, height: 1.45),
        ),
        if (suggestion != null) ...[
          const SizedBox(height: 8),
          Text(
            context.tr('quotations.planSuggestion', {
              'trucks': '${suggestion.truckCount}',
              'trips': '${suggestion.tripCount}',
              'qty': Formatters.number(suggestion.quantityPerTrip, locale: locale),
              'unit': unit,
              'capacity': Formatters.number(suggestion.capacityTons, locale: locale),
            }),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
          ),
          if (onApply != null && !plan.followsSuggestion) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: context.tr('quotations.applySuggestion'),
                outlined: true,
                onPressed: onApply,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _PlanStatus extends StatelessWidget {
  const _PlanStatus({required this.plan});

  final _QuotePlan plan;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final unit = QuantityUnits.label(context, plan.unit);
    final tone = plan.tone;
    final colors = switch (tone) {
      _PlanTone.ok => (const Color(0x142F6B4F), AppColors.success),
      _PlanTone.warning => (const Color(0x1AC9892C), AppColors.warning),
      _PlanTone.danger => (const Color(0x1A8B2E2E), AppColors.danger),
    };
    final lines = <String>[
      context.tr('quotations.planSummary', {
        'trucks': '${plan.truckCount}',
        'trips': '${plan.tripCount}',
        'quantity': Formatters.number(plan.plannedQuantity, locale: locale),
        'unit': unit,
      }),
      if (!plan.covers)
        context.tr('quotations.coverageShort', {
          'planned': Formatters.number(plan.plannedQuantity, locale: locale),
          'required': Formatters.number(plan.requiredQuantity, locale: locale),
          'unit': unit,
        })
      else if (plan.overshoot)
        context.tr('quotations.overshootShort', {
          'planned': Formatters.number(plan.plannedQuantity, locale: locale),
          'required': Formatters.number(plan.requiredQuantity, locale: locale),
          'unit': unit,
        })
      else
        context.tr('quotations.coverageOk'),
      if (plan.suggestion != null && !plan.followsSuggestion)
        context.tr('quotations.planSuggestionHint', {
          'trucks': '${plan.suggestion!.truckCount}',
          'trips': '${plan.suggestion!.tripCount}',
        }),
      if (plan.tripCount > plan.neededTrips)
        context.tr('quotations.tripsHint', {'count': '${plan.neededTrips}'}),
      plan.capacityOk
          ? context.tr('quotations.capacityOk', {
              'weight': Formatters.number(plan.weightPerTrip, locale: locale),
            })
          : context.tr('quotations.capacityShort', {
              'capacity': Formatters.number(plan.capacity, locale: locale),
              'weight': Formatters.number(plan.weightPerTrip, locale: locale),
            }),
      if (!plan.fleetOk)
        context.tr('quotations.fleetShort', {
          'needed': '${plan.truckCount}',
          'available': '${plan.fleetCount}',
        }),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.$2.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Text(
              lines[i],
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.$2,
                    fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w500,
                    height: 1.35,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

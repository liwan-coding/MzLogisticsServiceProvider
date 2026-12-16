import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../shared/models/truck.dart';
import '../../../shared/models/truck_type.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/detail_gradient_header.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../documents/presentation/required_documents_section.dart';
import '../../fleet/presentation/fleet_screen.dart';
import '../../truck_types/presentation/truck_type_providers.dart';
import '../../truck_types/presentation/truck_type_thumbnail.dart';
import 'trucks_screen.dart';

class TruckFormScreen extends ConsumerStatefulWidget {
  const TruckFormScreen({super.key, this.truckId});

  final int? truckId;

  @override
  ConsumerState<TruckFormScreen> createState() => _TruckFormScreenState();
}

class _TruckFormScreenState extends ConsumerState<TruckFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _plate = TextEditingController();
  final _capacity = TextEditingController();
  final _tripLimit = TextEditingController(
    text: '${Truck.defaultTripLoadLimitTons.round()}',
  );
  final _volume = TextEditingController();
  final _length = TextEditingController();
  final _width = TextEditingController();
  final _height = TextEditingController();
  final _axles = TextEditingController();
  final _year = TextEditingController();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _insurance = TextEditingController();
  String? _type;
  String _status = 'available';
  var _loading = false;
  var _hydrated = false;
  var _tripLimitTouched = false;
  final _pendingDocuments = <String, PendingUpload>{};

  @override
  void dispose() {
    _plate.dispose();
    _capacity.dispose();
    _tripLimit.dispose();
    _volume.dispose();
    _length.dispose();
    _width.dispose();
    _height.dispose();
    _axles.dispose();
    _year.dispose();
    _make.dispose();
    _model.dispose();
    _insurance.dispose();
    super.dispose();
  }

  void _hydrate(Truck truck) {
    if (_hydrated) {
      return;
    }
    _hydrated = true;
    _plate.text = truck.plateNumber ?? '';
    _capacity.text = _formatNumber(truck.capacityTons);
    _tripLimit.text =
        _formatNumber(truck.tripLoadLimitTons ?? truck.tripLoadTons);
    _tripLimitTouched = true;
    _volume.text = _formatNumber(truck.volumeCbm);
    _length.text = _formatNumber(truck.cargoLengthM);
    _width.text = _formatNumber(truck.cargoWidthM);
    _height.text = _formatNumber(truck.cargoHeightM);
    _axles.text = truck.axleCount?.toString() ?? '';
    _year.text = truck.year?.toString() ?? '';
    _make.text = truck.make ?? '';
    _model.text = truck.model ?? '';
    _insurance.text = truck.insuranceExpiresAt ?? '';
    _type = truck.type ?? _type;
    _status = truck.status ?? _status;
  }

  String _formatNumber(num? value) {
    if (value == null) {
      return '';
    }
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toString();
  }

  double? _optionalDouble(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      return null;
    }
    return double.tryParse(text);
  }

  int? _optionalInt(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      return null;
    }
    return int.tryParse(text);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _loading) {
      return;
    }
    final type = _type;
    if (type == null || type.isEmpty) {
      return;
    }
    setState(() => _loading = true);
    var leaving = false;
    int? createdId;
    final payload = {
      'plate_number': _plate.text.trim(),
      'type': type,
      'capacity_tons': double.parse(_capacity.text),
      'trip_load_limit_tons': double.parse(_tripLimit.text),
      'volume_cbm': _optionalDouble(_volume),
      'cargo_length_m': _optionalDouble(_length),
      'cargo_width_m': _optionalDouble(_width),
      'cargo_height_m': _optionalDouble(_height),
      'axle_count': _optionalInt(_axles),
      'status': _status,
      if (_year.text.isNotEmpty) 'year': int.tryParse(_year.text),
      if (_make.text.isNotEmpty) 'make': _make.text.trim(),
      if (_model.text.isNotEmpty) 'model': _model.text.trim(),
      if (_insurance.text.isNotEmpty)
        'insurance_expires_at': _insurance.text.trim(),
    };
    try {
      final repository = ref.read(fleetRepositoryProvider);
      final saved = widget.truckId == null
          ? await repository.createTruck(payload)
          : await repository.updateTruck(widget.truckId!, payload);
      if (widget.truckId == null) {
        createdId = saved.id;
      }
      for (final entry in _pendingDocuments.entries) {
        await repository.uploadTruckDocument(
          truckId: saved.id,
          type: entry.key,
          bytes: entry.value.bytes,
          filename: entry.value.filename,
        );
      }
      _pendingDocuments.clear();
      leaving = true;
      if (mounted) {
        showAppSnack(context, context.tr('trucks.saved'));
        context.go('/trucks');
      }
      ref.invalidate(trucksProvider);
      ref.invalidate(fleetTrucksProvider);
    } on ApiException catch (error) {
      if (mounted) {
        showAppSnack(context, error.message);
        final id = createdId;
        if (id != null) {
          leaving = true;
          context.go('/trucks/$id/edit');
        }
      }
    } finally {
      if (!leaving && mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.truckId != null;
    if (editing) {
      return AsyncBody(
        value: ref.watch(trucksProvider),
        onRetry: () => ref.invalidate(trucksProvider),
        builder: (page) {
          final truck =
              page.items.where((item) => item.id == widget.truckId).firstOrNull;
          if (truck != null) {
            _hydrate(truck);
          }
          return _form(context, truck);
        },
      );
    }
    return _form(context, null);
  }

  Widget _form(BuildContext context, Truck? truck) {
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);

    return Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: HomeLayout.contentMax),
            child: Form(
              key: _formKey,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: DetailGradientHeader(
                      title: widget.truckId == null
                          ? context.tr('trucks.add')
                          : context.tr('trucks.edit'),
                      subtitle: context.tr('trucks.formSubtitle'),
                      status: truck?.status ?? _status,
                      backLabel: context.tr('trucks.backToList'),
                      backPath: '/trucks',
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      sidePad,
                      16,
                      sidePad,
                      bottomPad + 72,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        MoveSectionCard(
                          title: context.tr('trucks.identitySection'),
                          child: Column(
                            children: [
                              AppTextField(
                                label: context.tr('trucks.plate'),
                                controller: _plate,
                                required: true,
                                validator: (value) => AppValidators.required(
                                  value,
                                  context.tr('validation.required'),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _typeDropdown(context),
                              const SizedBox(height: 12),
                              AppDropdown<String>(
                                label: context.tr('common.status'),
                                value: _status,
                                items: [
                                  for (final status in AppConfig.truckStatuses)
                                    DropdownMenuItem(
                                      value: status,
                                      child: Text(context.l10n.status(status)),
                                    ),
                                ],
                                onChanged: (value) => setState(
                                  () => _status = value ?? _status,
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.year'),
                                controller: _year,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.make'),
                                controller: _make,
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.model'),
                                controller: _model,
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.insurance'),
                                controller: _insurance,
                                hint: 'YYYY-MM-DD',
                                validator: (value) =>
                                    AppValidators.optionalCalendarDate(
                                  value,
                                  context.tr('validation.calendarDate'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        MoveSectionCard(
                          title: context.tr('documents.requiredTitle'),
                          child: RequiredDocumentsSection(
                            types: const [
                              'insurance',
                              'vehicle_registration',
                            ],
                            documents: truck?.documents ?? const [],
                            pending: _pendingDocuments,
                            canUpload: true,
                            showHeading: false,
                            onUpload: (type, bytes, filename) async {
                              final truckId = widget.truckId;
                              if (truckId == null) {
                                setState(() {
                                  _pendingDocuments[type] = PendingUpload(
                                    bytes: bytes,
                                    filename: filename,
                                  );
                                });
                                return;
                              }
                              await ref
                                  .read(fleetRepositoryProvider)
                                  .uploadTruckDocument(
                                    truckId: truckId,
                                    type: type,
                                    bytes: bytes,
                                    filename: filename,
                                  );
                              ref.invalidate(trucksProvider);
                              ref.invalidate(fleetTrucksProvider);
                              if (context.mounted) {
                                showAppSnack(
                                  context,
                                  context.tr('documents.uploaded'),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        MoveSectionCard(
                          title: context.tr('trucks.loadSection'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.tr('trucks.loadHint'),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(height: 1.4),
                              ),
                              const SizedBox(height: 16),
                              _responsivePair(
                                AppTextField(
                                  label: context.tr('trucks.capacityTons'),
                                  controller: _capacity,
                                  required: true,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  onChanged: (value) {
                                    if (_tripLimitTouched) {
                                      return;
                                    }
                                    final capacity =
                                        double.tryParse(value.trim());
                                    if (capacity == null || capacity <= 0) {
                                      return;
                                    }
                                    final next = capacity <
                                            Truck.defaultTripLoadLimitTons
                                        ? capacity
                                        : Truck.defaultTripLoadLimitTons;
                                    final text = _formatNumber(next);
                                    if (_tripLimit.text != text) {
                                      _tripLimit.text = text;
                                    }
                                  },
                                  validator: (value) =>
                                      AppValidators.positiveNumber(
                                    value,
                                    context.tr('validation.positive'),
                                  ),
                                ),
                                AppTextField(
                                  label: context.tr('trucks.tripLoadLimit'),
                                  controller: _tripLimit,
                                  required: true,
                                  hint: context.tr('trucks.tripLoadLimitHint'),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  onChanged: (_) => _tripLimitTouched = true,
                                  validator: (value) {
                                    final positive =
                                        AppValidators.positiveNumber(
                                      value,
                                      context.tr('validation.positive'),
                                    );
                                    if (positive != null) {
                                      return positive;
                                    }
                                    final limit =
                                        double.tryParse(value?.trim() ?? '');
                                    final capacity =
                                        double.tryParse(_capacity.text.trim());
                                    if (limit != null &&
                                        capacity != null &&
                                        limit > capacity + 0.0001) {
                                      return context.tr(
                                        'trucks.tripLoadLimitAboveCapacity',
                                      );
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.volume'),
                                controller: _volume,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (value) =>
                                    AppValidators.optionalPositiveNumber(
                                  value,
                                  context.tr('validation.positive'),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _dimensionFields(context),
                              const SizedBox(height: 12),
                              AppTextField(
                                label: context.tr('trucks.axles'),
                                controller: _axles,
                                keyboardType: TextInputType.number,
                                validator: (value) =>
                                    AppValidators.optionalPositiveInt(
                                  value,
                                  context.tr('validation.positive'),
                                ),
                              ),
                              if (truck == null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  context.tr('trucks.equipmentAfterSave'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(height: 1.4),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (truck != null) ...[
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('trucks.equipmentSection'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  context.tr('trucks.equipmentHint'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(height: 1.4),
                                ),
                                const SizedBox(height: 12),
                                if (truck.equipment.isEmpty)
                                  Text(context.tr('trucks.equipmentEmpty'))
                                else
                                  for (final item in truck.equipment)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        [
                                          item.name ?? '',
                                          if (item.quantity != null)
                                            '${item.quantity}',
                                        ]
                                            .where((part) => part.isNotEmpty)
                                            .join(' · '),
                                      ),
                                    ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: OutlinedButton.icon(
                                    onPressed: () => context.go('/equipment'),
                                    icon: const Icon(
                                      Icons.handyman_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      context.tr('trucks.manageEquipment'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: PrimaryActionBar(
            child: PrimaryActionButton(
              label: context.tr('common.save'),
              icon: Icons.save_outlined,
              onPressed: _loading ? null : _save,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dimensionFields(BuildContext context) {
    return _responsiveTriple(
      AppTextField(
        label: context.tr('trucks.length'),
        controller: _length,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (value) => AppValidators.optionalPositiveNumber(
          value,
          context.tr('validation.positive'),
        ),
      ),
      AppTextField(
        label: context.tr('trucks.width'),
        controller: _width,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (value) => AppValidators.optionalPositiveNumber(
          value,
          context.tr('validation.positive'),
        ),
      ),
      AppTextField(
        label: context.tr('trucks.height'),
        controller: _height,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (value) => AppValidators.optionalPositiveNumber(
          value,
          context.tr('validation.positive'),
        ),
      ),
    );
  }

  Widget _responsivePair(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(children: [first, const SizedBox(height: 12), second]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _responsiveTriple(Widget first, Widget second, Widget third) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            children: [
              first,
              const SizedBox(height: 12),
              second,
              const SizedBox(height: 12),
              third,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
            const SizedBox(width: 12),
            Expanded(child: third),
          ],
        );
      },
    );
  }

  Widget _typeDropdown(BuildContext context) {
    final catalog = ref.watch(catalogTruckTypesProvider);
    return catalog.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => Text(context.tr('common.error')),
      data: (types) {
        final options = [...types];
        if (_type != null &&
            _type!.isNotEmpty &&
            !options.any((item) => item.code == _type)) {
          options.insert(0, TruckTypeOption.fallback(_type!));
        }
        final value = options.any((item) => item.code == _type)
            ? _type
            : options.firstOrNull?.code;
        if (value != null && value != _type) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _type = value);
            }
          });
        }
        return AppDropdown<String>(
          label: context.tr('quotations.truckType'),
          value: value,
          required: true,
          items: [
            for (final type in options)
              DropdownMenuItem(
                value: type.code,
                child: Row(
                  children: [
                    TruckTypeThumbnail(url: type.imageUrl),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        type.displayName(context.l10n.isRtl),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (selected) => setState(() => _type = selected ?? _type),
        );
      },
    );
  }
}

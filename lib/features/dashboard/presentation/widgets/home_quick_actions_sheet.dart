import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/permissions/app_permissions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/providers/session_provider.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Opens from center + — quick actions bottom sheet (mockup).
Future<void> showHomeQuickActionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => const _HomeQuickActionsSheet(),
  );
}

class _HomeQuickActionsSheet extends ConsumerWidget {
  const _HomeQuickActionsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canShipments =
        session.permissions.can(AppPermissions.shipmentsView);
    final canQuotations =
        session.permissions.can(AppPermissions.quotationsView);
    final canDispatch = session.permissions.can(AppPermissions.tripsAssign);
    final canTrips = session.permissions.can(AppPermissions.tripsView);

    final items = <_SheetAction>[
      if (canShipments)
        _SheetAction(
          context.tr('dashboard.qaNewShipment'),
          Icons.add_box_outlined,
          '/shipments',
          HomeV2Tokens.amber,
        ),
      if (canShipments || canQuotations)
        _SheetAction(
          context.tr('dashboard.qaRequestQuote'),
          Icons.edit_note_outlined,
          canShipments ? '/shipments' : '/quotations',
          HomeV2Tokens.orange,
        ),
      if (canDispatch)
        _SheetAction(
          context.tr('dashboard.qaAssignTrip'),
          Icons.assignment_ind_outlined,
          '/dispatch',
          HomeV2Tokens.crimson,
        )
      else if (canTrips)
        _SheetAction(
          context.tr('dashboard.qaAssignTrip'),
          Icons.assignment_ind_outlined,
          '/trips',
          HomeV2Tokens.crimson,
        ),
      if (canQuotations)
        _SheetAction(
          context.tr('dashboard.qaQuotations'),
          Icons.request_quote_outlined,
          '/quotations',
          HomeV2Tokens.brandAmber,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.tr('dashboard.quickActions'),
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              for (final item in items) ...[
                HomePressScale(
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(item.path);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: item.accent.withValues(alpha: isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, color: item.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.label,
                            style: TextStyle(
                              color: isDark ? AppColors.cream : AppColors.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: isDark
                              ? AppColors.onSidebarMuted
                              : AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction {
  const _SheetAction(this.label, this.icon, this.path, this.accent);
  final String label;
  final IconData icon;
  final String path;
  final Color accent;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import '../../core/utils/breakpoints.dart';
import '../providers/session_provider.dart';
import 'app_button.dart';
import 'icon_well.dart';
import 'phone_list.dart';

class PageHeaderAction {
  const PageHeaderAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool primary;
  final bool outlined;
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.headerActions = const [],
    this.trailing,
    this.icon,
    this.tone,
    this.hideIcon = false,
    this.phoneHideChrome = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<PageHeaderAction> headerActions;
  final Widget? trailing;
  final IconData? icon;
  final IconTone? tone;
  final bool hideIcon;

  /// When true on phone, omit the title/icon block (AppBar already shows it).
  final bool phoneHideChrome;

  bool _isMostlyLtr(String value) {
    return RegExp(r'^[\x00-\x7F\-_/.:#\s]+$').hasMatch(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final visual = PageVisuals.of(path);
    final resolvedIcon = icon ?? visual.icon;
    final resolvedTone = tone ?? visual.tone;
    final phone = isPhoneLayout(context);
    final compact = MediaQuery.sizeOf(context).width < Breakpoints.phone;

    final resolvedActions = _resolveActions(context);

    if (phone && phoneHideChrome && resolvedActions.isEmpty && trailing == null) {
      return const SizedBox.shrink();
    }

    final titleStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          height: 1.35,
          fontSize: compact ? 20 : 24,
        );
    final subtitleStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.muted,
          height: 1.45,
          fontSize: phone ? 13 : null,
        );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: titleStyle,
          textDirection: _isMostlyLtr(title) ? TextDirection.ltr : null,
          textAlign: TextAlign.start,
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: subtitleStyle,
            textDirection: _isMostlyLtr(subtitle!) ? TextDirection.ltr : null,
            textAlign: TextAlign.start,
          ),
        ],
      ],
    );

    final lead = (hideIcon || (phone && phoneHideChrome))
        ? (phone && phoneHideChrome ? const SizedBox.shrink() : titleBlock)
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconWell(
                icon: resolvedIcon,
                tone: resolvedTone,
                size: compact ? IconWellSize.md : IconWellSize.lg,
              ),
              const SizedBox(width: 12),
              Expanded(child: titleBlock),
            ],
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = !Breakpoints.isDesktop(context) || constraints.maxWidth < 720;
        if (stacked || resolvedActions.isEmpty && trailing == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!(phone && phoneHideChrome)) lead,
              if (resolvedActions.isNotEmpty) ...[
                if (!(phone && phoneHideChrome)) const SizedBox(height: 10),
                Align(
                  alignment: phone
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: phone ? WrapAlignment.end : WrapAlignment.start,
                    children: resolvedActions,
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(height: 12),
                trailing!,
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: lead),
            const SizedBox(width: 16),
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [...resolvedActions, ?trailing],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _resolveActions(BuildContext context) {
    if (headerActions.isNotEmpty) {
      final phone = isPhoneLayout(context);
      if (!phone || headerActions.length == 1) {
        return [
          for (final action in headerActions)
            AppButton(
              label: action.label,
              icon: action.icon,
              compact: phone,
              outlined: action.outlined ||
                  (!action.primary && headerActions.length > 1),
              onPressed: action.onPressed,
            ),
        ];
      }
      final primary = headerActions.firstWhere(
        (a) => a.primary,
        orElse: () => headerActions.last,
      );
      final secondary =
          headerActions.where((a) => !identical(a, primary)).toList();
      return [
        AppButton(
          label: primary.label,
          icon: primary.icon,
          compact: true,
          onPressed: primary.onPressed,
        ),
        if (secondary.isNotEmpty)
          PopupMenuButton<int>(
            tooltip: context.tr('common.actions'),
            itemBuilder: (context) => [
              for (var i = 0; i < secondary.length; i++)
                PopupMenuItem<int>(
                  value: i,
                  child: Row(
                    children: [
                      if (secondary[i].icon != null) ...[
                        Icon(secondary[i].icon, size: 18),
                        const SizedBox(width: 8),
                      ],
                      Expanded(child: Text(secondary[i].label)),
                    ],
                  ),
                ),
            ],
            onSelected: (index) => secondary[index].onPressed(),
            child: Material(
              color: AppColors.chipBg,
              shape: const StadiumBorder(
                side: BorderSide(color: AppColors.border),
              ),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(Icons.more_horiz, color: AppColors.ink, size: 20),
              ),
            ),
          ),
      ];
    }
    return actions;
  }
}

class PendingReviewBanner extends ConsumerWidget {
  const PendingReviewBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(sessionProvider).user?.organization?.status;
    final messageKey = switch (status) {
      'rejected' => 'auth.restrictedRejected',
      'suspended' => 'auth.restrictedSuspended',
      _ => 'auth.pendingReview',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          IconWell(
            icon: Icons.hourglass_top_rounded,
            tone: IconTone.warning,
            size: IconWellSize.sm,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(context.tr(messageKey), style: const TextStyle(height: 1.45)),
          ),
        ],
      ),
    );
  }
}

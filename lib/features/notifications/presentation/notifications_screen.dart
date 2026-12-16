import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/app_notification.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';

final notificationStatusProvider = StateProvider<String?>((ref) => null);
final notificationsProvider = FutureProvider.autoDispose((ref) async {
  final status = ref.watch(notificationStatusProvider);
  final page = await ref
      .watch(notificationRepositoryProvider)
      .list(status: status);
  return resolveFilteredPage(
    live: page,
    page: 1,
    perPage: 50,
    matches: (item) {
      if (status == 'unread') return item.isUnread;
      if (status == 'read') return !item.isUnread;
      return true;
    },
  );
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final statusFilter = ref.watch(notificationStatusProvider);
    final async = ref.watch(notificationsProvider);
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);

    final total = async.asData?.value.total;
    final countLabel = total == null
        ? context.tr('notifications.titleShort')
        : context.tr(
            total == 1
                ? 'notifications.resultCountOne'
                : 'notifications.resultCountOther',
            {'count': '$total'},
          );

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(notificationsProvider);
        await ref.read(notificationsProvider.future);
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: HomeLayout.contentMax),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: GradientHeader(
                  title: context.tr('notifications.titleShort'),
                  countLabel: countLabel,
                  description: context.tr('notifications.listDescription'),
                  chrome: const GradientHeaderChrome(),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(notificationRepositoryProvider)
                            .markAllRead();
                        ref.invalidate(notificationsProvider);
                      },
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: Text(
                        context.tr('common.markAllRead'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HomeV2Tokens.brand,
                        side: const BorderSide(color: HomeV2Tokens.brand),
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: FilterChipBar(
                    chips: [
                      FilterChipSpec(
                        id: 'all',
                        label: context.tr('notifications.filterAll'),
                        selected: statusFilter == null,
                        onTap: () => ref
                            .read(notificationStatusProvider.notifier)
                            .state = null,
                      ),
                      FilterChipSpec(
                        id: 'unread',
                        label: context.tr('notifications.unread'),
                        selected: statusFilter == 'unread',
                        onTap: () => ref
                            .read(notificationStatusProvider.notifier)
                            .state = 'unread',
                      ),
                      FilterChipSpec(
                        id: 'read',
                        label: context.tr('notifications.read'),
                        selected: statusFilter == 'read',
                        onTap: () => ref
                            .read(notificationStatusProvider.notifier)
                            .state = 'read',
                      ),
                    ],
                  ),
                ),
              ),
              ...async.when(
                skipLoadingOnReload: true,
                loading: () => [
                  const SliverFillRemaining(child: LoadingState()),
                ],
                error: (_, __) => [
                  SliverFillRemaining(
                    child: ErrorState(
                      message: context.tr('common.error'),
                      onRetry: () => ref.invalidate(notificationsProvider),
                    ),
                  ),
                ],
                data: (page) {
                  if (page.isEmpty) {
                    final filtered = statusFilter != null;
                    return [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            sidePad,
                            24,
                            sidePad,
                            bottomPad,
                          ),
                          child: EmptyState(
                            message: context.tr(
                              filtered
                                  ? 'notifications.emptyFiltered'
                                  : 'notifications.empty',
                            ),
                            icon: Icons.notifications_outlined,
                          ),
                        ),
                      ),
                    ];
                  }
                  return [
                    SliverPadding(
                      padding:
                          EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = page.items[index];
                            final body = _body(context, item);
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom:
                                    index < page.items.length - 1 ? 12 : 0,
                              ),
                              child: HomeSectionStagger(
                                index: index,
                                child: TicketCard(
                                  onTap: () => _open(context, ref, item),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _title(context, item),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? AppColors.cream
                                                    : AppColors.ink,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          StatusPill(
                                            status: item.isUnread
                                                ? 'unread'
                                                : 'read',
                                            label: context.tr(
                                              item.isUnread
                                                  ? 'notifications.unread'
                                                  : 'notifications.read',
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (body != null) ...[
                                        const TicketDashedDivider(),
                                        Text(
                                          body,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Theme.of(context)
                                                        .brightness ==
                                                    Brightness.dark
                                                ? AppColors.onSidebarMuted
                                                : AppColors.inkGray,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Text(
                                        Formatters.dateTime(
                                          item.createdAt,
                                          locale: locale,
                                        ),
                                        style: TextStyle(
                                          color: Theme.of(context)
                                                      .brightness ==
                                                  Brightness.dark
                                              ? AppColors.onSidebarMuted
                                              : AppColors.muted,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                          childCount: page.items.length,
                        ),
                      ),
                    ),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _title(BuildContext context, AppNotification item) {
  final text = item.textTitle(Localizations.localeOf(context).languageCode);
  return text.isEmpty ? context.tr('notifications.title') : text;
}

String? _body(BuildContext context, AppNotification item) {
  final text = item.textBody(Localizations.localeOf(context).languageCode);
  return text.isEmpty ? null : text;
}

Future<void> _open(
  BuildContext context,
  WidgetRef ref,
  AppNotification item,
) async {
  final path = _notificationPath(item);
  if (item.isUnread) {
    await ref.read(notificationRepositoryProvider).markRead(item.id);
    ref.invalidate(notificationsProvider);
  }
  if (path != null && context.mounted) {
    context.push(path);
  }
}

String? _notificationPath(AppNotification item) {
  final id = item.targetId;
  return switch (item.targetType) {
    'shipment' => id == null ? null : '/shipments/$id',
    'quotation' => id == null ? null : '/quotations/$id',
    'job' => id == null ? null : '/jobs/$id',
    'trip' => id == null ? null : '/trips/$id',
    'settlement' || 'invoice' || 'payment' || 'wallet' => '/finance',
    'organization' => '/company',
    _ => null,
  };
}

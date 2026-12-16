import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/permissions/app_permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import '../../core/utils/breakpoints.dart';
import '../../features/dashboard/presentation/widgets/home_quick_actions_sheet.dart';
import '../providers/session_provider.dart';
import 'confirm_dialog.dart';
import 'icon_well.dart';

enum NavSection { operations, fleet, finance, account }

class NavDestination {
  const NavDestination({
    required this.path,
    required this.labelKey,
    required this.icon,
    required this.selectedIcon,
    this.shortLabelKey,
    this.section = NavSection.operations,
    this.permission,
    this.anyPermissions,
  });

  final String path;
  final String labelKey;
  final String? shortLabelKey;
  final IconData icon;
  final IconData selectedIcon;
  final NavSection section;
  final String? permission;
  final List<String>? anyPermissions;
}

const sidebarDestinations = <NavDestination>[
  NavDestination(
    path: '/dashboard',
    labelKey: 'nav.dashboard',
    shortLabelKey: 'nav.tabHome',
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard_rounded,
    permission: AppPermissions.dashboardView,
  ),
  NavDestination(
    path: '/shipments',
    labelKey: 'nav.shipments',
    shortLabelKey: 'nav.tabShipments',
    icon: Icons.local_shipping_outlined,
    selectedIcon: Icons.local_shipping_rounded,
    permission: AppPermissions.shipmentsView,
  ),
  NavDestination(
    path: '/quotations',
    labelKey: 'nav.quotations',
    icon: Icons.request_quote_outlined,
    selectedIcon: Icons.request_quote_rounded,
    permission: AppPermissions.quotationsView,
  ),
  NavDestination(
    path: '/projects',
    labelKey: 'nav.projects',
    icon: Icons.folder_outlined,
    selectedIcon: Icons.folder_rounded,
    permission: AppPermissions.jobsView,
  ),
  NavDestination(
    path: '/jobs',
    labelKey: 'nav.jobs',
    shortLabelKey: 'nav.tabJobs',
    icon: Icons.work_outline_rounded,
    selectedIcon: Icons.work_rounded,
    permission: AppPermissions.jobsView,
  ),
  NavDestination(
    path: '/trips',
    labelKey: 'nav.trips',
    shortLabelKey: 'nav.tabTrips',
    icon: Icons.route_outlined,
    selectedIcon: Icons.route_rounded,
    permission: AppPermissions.tripsView,
  ),
  NavDestination(
    path: '/dispatch',
    labelKey: 'nav.dispatch',
    icon: Icons.assignment_ind_outlined,
    selectedIcon: Icons.assignment_ind_rounded,
    permission: AppPermissions.tripsAssign,
  ),
  NavDestination(
    path: '/trucks',
    labelKey: 'nav.trucks',
    shortLabelKey: 'nav.tabTrucks',
    icon: Icons.fire_truck_outlined,
    selectedIcon: Icons.fire_truck,
    section: NavSection.fleet,
    permission: AppPermissions.fleetView,
  ),
  NavDestination(
    path: '/truck-types',
    labelKey: 'nav.truckTypes',
    icon: Icons.category_outlined,
    selectedIcon: Icons.category_rounded,
    section: NavSection.fleet,
    permission: AppPermissions.fleetManage,
  ),
  NavDestination(
    path: '/equipment',
    labelKey: 'nav.equipment',
    icon: Icons.handyman_outlined,
    selectedIcon: Icons.handyman_rounded,
    section: NavSection.fleet,
    permission: AppPermissions.fleetView,
  ),
  NavDestination(
    path: '/drivers',
    labelKey: 'nav.drivers',
    icon: Icons.badge_outlined,
    selectedIcon: Icons.badge_rounded,
    section: NavSection.fleet,
    permission: AppPermissions.driversView,
  ),
  NavDestination(
    path: '/finance',
    labelKey: 'nav.finance',
    icon: Icons.account_balance_outlined,
    selectedIcon: Icons.account_balance_rounded,
    section: NavSection.finance,
    anyPermissions: [
      AppPermissions.paymentsView,
      AppPermissions.invoicesView,
      AppPermissions.settlementsView,
      AppPermissions.walletsView,
    ],
  ),
  NavDestination(
    path: '/notifications',
    labelKey: 'nav.notifications',
    icon: Icons.notifications_outlined,
    selectedIcon: Icons.notifications_rounded,
    section: NavSection.account,
  ),
  NavDestination(
    path: '/company',
    labelKey: 'nav.company',
    icon: Icons.apartment_outlined,
    selectedIcon: Icons.apartment_rounded,
    section: NavSection.account,
    permission: AppPermissions.companyManage,
  ),
  NavDestination(
    path: '/users',
    labelKey: 'nav.users',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
    section: NavSection.account,
    permission: AppPermissions.usersManage,
  ),
  NavDestination(
    path: '/profile',
    labelKey: 'nav.profile',
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    section: NavSection.account,
  ),
];

List<NavDestination> visibleDestinations(SessionState session) {
  return sidebarDestinations.where((item) {
    if (session.isAccountRestricted) {
      if (!session.allowsRestrictedPath(item.path)) {
        return false;
      }
      if (item.path == '/dashboard' || item.path == '/profile') {
        return true;
      }
    }
    if (item.permission != null && !session.permissions.can(item.permission!)) {
      return false;
    }
    if (item.anyPermissions != null && !session.permissions.any(item.anyPermissions!)) {
      return false;
    }
    return true;
  }).toList();
}

String navSectionLabel(NavSection section) {
  return switch (section) {
    NavSection.operations => 'nav.operations',
    NavSection.fleet => 'nav.fleet',
    NavSection.finance => 'nav.finance',
    NavSection.account => 'nav.account',
  };
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const double _minUsableSize = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final items = visibleDestinations(session);
    final location = GoRouterState.of(context).uri.path;
    final size = MediaQuery.sizeOf(context);
    if (size.width < _minUsableSize || size.height < _minUsableSize) {
      return const ColoredBox(color: AppColors.surface);
    }
    final desktop = Breakpoints.isDesktop(context);
    final isDashboardHome =
        location == '/dashboard' || location == '/' || location.isEmpty;
    // Screens that own a seamless in-body GradientHeader (no shell chrome).
    final isSeamlessHeader = isDashboardHome ||
        location == '/trips' ||
        location == '/trips/' ||
        RegExp(r'^/trips/\d+$').hasMatch(location) ||
        location == '/shipments' ||
        location == '/shipments/' ||
        RegExp(r'^/shipments/\d+$').hasMatch(location) ||
        location == '/quotations' ||
        location == '/quotations/' ||
        RegExp(r'^/quotations/\d+$').hasMatch(location) ||
        location == '/projects' ||
        location == '/projects/' ||
        RegExp(r'^/projects/\d+$').hasMatch(location) ||
        location == '/jobs' ||
        location == '/jobs/' ||
        RegExp(r'^/jobs/\d+$').hasMatch(location) ||
        location == '/dispatch' ||
        location == '/dispatch/' ||
        location == '/more' ||
        location == '/more/' ||
        location == '/trucks' ||
        location == '/trucks/' ||
        location == '/trucks/new' ||
        RegExp(r'^/trucks/\d+/edit$').hasMatch(location) ||
        location == '/truck-types' ||
        location == '/truck-types/' ||
        location == '/equipment' ||
        location == '/equipment/' ||
        location == '/drivers' ||
        location == '/drivers/' ||
        location == '/finance' ||
        location == '/finance/' ||
        location == '/notifications' ||
        location == '/notifications/' ||
        location == '/company' ||
        location == '/company/' ||
        location == '/users' ||
        location == '/users/' ||
        location == '/profile' ||
        location == '/profile/';

    if (desktop) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(items: items, location: location),
            Expanded(
              child: Column(
                children: [
                  // Seamless screens own their gradient header chrome.
                  if (!isSeamlessHeader) _TopBar(location: location),
                  Expanded(
                    child: ColoredBox(
                      color: AppColors.surface,
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final mobileTabs = _mobileTabs(items);
    final currentIndex = _mobileIndex(mobileTabs, location);
    // Seamless screens use in-body GradientHeader (no duplicate AppBar).
    final showAppBar = size.width >= 160 && !isSeamlessHeader;
    final showAppBarActions = size.width >= 280;
    final parent = _parentPath(location);
    final visual = PageVisuals.of(location);
    // Center + → Dispatch when assign permission exists; else hide (TODO).
    final showCenterAction =
        session.permissions.can(AppPermissions.tripsAssign);

    final showMobileNav = mobileTabs.length >= 2;
    // Float clearance so scroll content clears the liquid-glass bar.
    final floatClearance = showMobileNav ? _MobileNav.floatClearance : 0.0;
    final bodyPadding = MediaQuery.paddingOf(context);
    return Scaffold(
      extendBody: showMobileNav,
      appBar: showAppBar
          ? AppBar(
              automaticallyImplyLeading: false,
              // Theme AppBarTheme uses white — force transparency so flexibleSpace
              // warm gradient paints through on phone chrome.
              forceMaterialTransparency: true,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              foregroundColor: AppColors.cream,
              iconTheme: const IconThemeData(color: AppColors.cream),
              actionsIconTheme: const IconThemeData(color: AppColors.cream),
              systemOverlayStyle: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
              ),
              flexibleSpace: const SizedBox.expand(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.headerWarmGradient,
                  ),
                ),
              ),
              // Compact goldcom home chrome (was 70) — keep warm gradient, less height.
              toolbarHeight: isDashboardHome ? 52 : 48,
              leadingWidth: isDashboardHome && parent == null
                  ? (showAppBarActions ? 88 : 0)
                  : (parent == null ? 0 : 44),
              leading: parent != null
                  ? IconButton(
                      tooltip: context.tr('common.back'),
                      onPressed: () => context.go(parent),
                      icon: Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.arrow_forward
                            : Icons.arrow_back,
                        color: AppColors.cream,
                        size: 22,
                      ),
                    )
                  : (isDashboardHome && showAppBarActions
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!session.isAccountRestricted)
                                _RoundChromeAction(
                                  tooltip: context.tr('nav.notifications'),
                                  icon: Icons.notifications_outlined,
                                  onPressed: () =>
                                      context.go('/notifications'),
                                ),
                              if (!session.isAccountRestricted)
                                const SizedBox(width: 6),
                              _RoundChromeAction(
                                tooltip: context.tr('nav.language'),
                                icon: Icons.language,
                                onPressed: () => ref
                                    .read(localeControllerProvider.notifier)
                                    .toggle(),
                              ),
                            ],
                          ),
                        )
                      : null),
              titleSpacing: parent == null ? 8 : 4,
              title: parent == null
                  ? Align(
                      alignment: isDashboardHome
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: isDashboardHome
                          ? const _HomeBrandTile()
                          : const BrandMark(
                              size: 28,
                              wordmark: true,
                              onDark: true,
                            ),
                    )
                  : Row(
                      children: [
                        Icon(
                          visual.icon,
                          size: 22,
                          color: AppColors.cream,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(_titleKey(location)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.cream,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
              actions: [
                if (showAppBarActions && !isDashboardHome) ...[
                  if (!session.isAccountRestricted)
                    IconButton(
                      tooltip: context.tr('nav.notifications'),
                      onPressed: () => context.go('/notifications'),
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: AppColors.cream,
                        size: 24,
                      ),
                    ),
                  IconButton(
                    tooltip: context.tr('nav.language'),
                    onPressed: () =>
                        ref.read(localeControllerProvider.notifier).toggle(),
                    icon: const Icon(
                      Icons.language,
                      color: AppColors.cream,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else if (isDashboardHome)
                  const SizedBox(width: 12),
              ],
            )
          : null,
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: bodyPadding.copyWith(
            bottom: bodyPadding.bottom + floatClearance,
          ),
        ),
        child: ColoredBox(color: AppColors.surface, child: child),
      ),
      bottomNavigationBar: showMobileNav
          ? _MobileNav(
              tabs: mobileTabs,
              currentIndex: currentIndex < 0 ? 0 : currentIndex,
              // Jobs/Trucks live under More; center + is Dispatch assign.
              showCenterAction: showCenterAction,
              onCenterAction: showCenterAction
                  ? () => showHomeQuickActionsSheet(context)
                  : null,
            )
          : null,
    );
  }

  String? _parentPath(String location) {
    final parts = Uri.parse(location).pathSegments;
    if (parts.length < 2) {
      return null;
    }
    if (parts.last == 'new' || parts.last == 'edit') {
      return '/${parts.first}';
    }
    return '/${parts.sublist(0, parts.length - 1).join('/')}';
  }

  /// Phone tabs: Home · Shipments · (center +) · Trips · More.
  /// Jobs & Trucks intentionally omitted — available via More + desktop sidebar.
  List<NavDestination> _mobileTabs(List<NavDestination> items) {
    final preferred = ['/dashboard', '/shipments', '/trips'];
    final tabs = <NavDestination>[];
    for (final path in preferred) {
      final match = items.where((item) => item.path == path);
      if (match.isNotEmpty) {
        tabs.add(match.first);
      }
    }
    tabs.add(
      const NavDestination(
        path: '/more',
        labelKey: 'nav.more',
        shortLabelKey: 'nav.tabMore',
        icon: Icons.apps_outlined,
        selectedIcon: Icons.apps_rounded,
        section: NavSection.account,
      ),
    );
    return tabs;
  }

  int _mobileIndex(List<NavDestination> tabs, String location) {
    for (var index = 0; index < tabs.length - 1; index++) {
      final path = tabs[index].path;
      if (location == path || location.startsWith('$path/')) {
        return index;
      }
    }
    return tabs.length - 1;
  }

  String _titleKey(String location) {
    if (location.startsWith('/shipments')) return 'nav.shipments';
    if (location.startsWith('/quotations')) return 'nav.quotations';
    if (location.startsWith('/projects')) return 'nav.projects';
    if (location.startsWith('/jobs')) return 'nav.jobs';
    if (location.startsWith('/trips')) return 'nav.trips';
    if (location.startsWith('/dispatch')) return 'nav.dispatch';
    if (location.startsWith('/truck-types')) return 'nav.truckTypes';
    if (location.startsWith('/trucks')) return 'nav.trucks';
    if (location.startsWith('/equipment')) return 'nav.equipment';
    if (location.startsWith('/drivers')) return 'nav.drivers';
    if (location.startsWith('/finance')) return 'nav.finance';
    if (location.startsWith('/notifications')) return 'nav.notifications';
    if (location.startsWith('/company')) return 'nav.company';
    if (location.startsWith('/users')) return 'nav.users';
    if (location.startsWith('/profile')) return 'nav.profile';
    if (location.startsWith('/more')) return 'nav.more';
    if (location.startsWith('/fleet')) return 'nav.fleet';
    return 'nav.dashboard';
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user;
    final initials = _initials(user?.name ?? '');
    final onWarm = AppColors.cream;
    return Container(
      height: 52,
      padding: EdgeInsets.symmetric(
        horizontal: Breakpoints.isLarge(context) ? 24 : 16,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.headerWarmGradient,
      ),
      child: Row(
        children: [
          Icon(
            PageVisuals.of(location).icon,
            size: 20,
            color: onWarm,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr(_desktopTitle(location)),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    fontSize: 16,
                    color: onWarm,
                  ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: () => ref.read(localeControllerProvider.notifier).toggle(),
                      style: TextButton.styleFrom(
                        foregroundColor: onWarm,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.language, size: 16),
                      label: Text(context.tr('nav.language')),
                    ),
                    if (!ref.watch(sessionProvider).isAccountRestricted)
                      IconButton(
                        tooltip: context.tr('nav.notifications'),
                        onPressed: () => context.go('/notifications'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.notifications_outlined, color: onWarm, size: 20),
                      ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => context.go('/profile'),
                      borderRadius: BorderRadius.circular(20),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.cream.withValues(alpha: 0.92),
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: AppColors.burgundyDeep,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.name ?? '',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                    fontSize: 13,
                                    color: onWarm,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                                Text(
                                  user?.organization?.name ?? user?.primaryRole ?? '',
                                  style: TextStyle(
                                    color: onWarm.withValues(alpha: 0.85),
                                    fontSize: 11,
                                    height: 1.2,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'MX';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  String _desktopTitle(String location) {
    if (location.startsWith('/shipments')) return 'nav.shipments';
    if (location.startsWith('/quotations')) return 'nav.quotations';
    if (location.startsWith('/projects')) return 'nav.projects';
    if (location.startsWith('/jobs')) return 'nav.jobs';
    if (location.startsWith('/trips')) return 'nav.trips';
    if (location.startsWith('/dispatch')) return 'nav.dispatch';
    if (location.startsWith('/truck-types')) return 'nav.truckTypes';
    if (location.startsWith('/trucks')) return 'nav.trucks';
    if (location.startsWith('/equipment')) return 'nav.equipment';
    if (location.startsWith('/drivers')) return 'nav.drivers';
    if (location.startsWith('/finance')) return 'nav.finance';
    if (location.startsWith('/notifications')) return 'nav.notifications';
    if (location.startsWith('/company')) return 'nav.company';
    if (location.startsWith('/users')) return 'nav.users';
    if (location.startsWith('/profile')) return 'nav.profile';
    if (location.startsWith('/fleet')) return 'nav.fleet';
    return 'nav.dashboard';
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.items,
    required this.location,
  });

  final List<NavDestination> items;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user;
    final sections = NavSection.values
        .map((section) => (section: section, items: items.where((item) => item.section == section).toList()))
        .where((group) => group.items.isNotEmpty)
        .toList();

    // Solid fill so FleetYu concave cutouts match the rail (no gradient seam).
    return ColoredBox(
      color: AppColors.sidebar,
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          child: SizedBox(
            width: Breakpoints.sidebarWidth(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandMark(size: 40, onDark: true, wordmark: true),
                  ),
                ),
                Divider(
                  height: 1,
                  color: AppColors.onSidebar.withValues(alpha: 0.08),
                ),
                Expanded(
                  child: ListView(
                    // End padding 0 so the active cutout can flush into the canvas.
                    padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
                    children: [
                      for (final group in sections) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 10, 16, 6),
                          child: Text(
                            context.tr(navSectionLabel(group.section)).toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.onSidebarMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              height: 1.35,
                            ),
                          ),
                        ),
                        for (final item in group.items)
                          _SideItem(
                            item: item,
                            selected: location == item.path || location.startsWith('${item.path}/'),
                          ),
                        const SizedBox(height: 6),
                      ],
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: AppColors.onSidebar.withValues(alpha: 0.08),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: TextButton.icon(
                    onPressed: () async {
                      final confirmed = await showConfirmDialog(
                        context,
                        message: context.tr('common.logoutConfirm'),
                        confirmLabel: context.tr('nav.logout'),
                      );
                      if (confirmed && context.mounted) {
                        await ref.read(sessionProvider.notifier).logout();
                      }
                    },
                    icon: const Icon(Icons.logout, color: AppColors.onSidebarMuted),
                    label: Text(
                      context.tr('nav.logout'),
                      style: const TextStyle(color: AppColors.onSidebarMuted),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.sidebarHover,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.onSidebar.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Text(
                      user?.organization?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.onSidebar,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({required this.item, required this.selected});

  final NavDestination item;
  final bool selected;

  static const double _concave = 16;
  static const double _startRadius = 22;

  void _go(BuildContext context) {
    context.go(item.path);
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = context.tr(item.labelKey);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (selected) {
      // InkWell needs BorderRadius (not BorderRadiusDirectional).
      final activeRadius = rtl
          ? const BorderRadius.horizontal(right: Radius.circular(_startRadius))
          : const BorderRadius.horizontal(left: Radius.circular(_startRadius));
      // FleetYu scoops: canvas pad + sidebar rounded overlay (in-flow, not clipped).
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: 12, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SidebarConcaveScoop(top: true, rtl: rtl, size: _concave),
            Material(
              color: AppColors.surface,
              borderRadius: activeRadius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _go(context),
                borderRadius: activeRadius,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 14, 10),
                  child: _SideItemBody(
                    item: item,
                    selected: true,
                    label: label,
                  ),
                ),
              ),
            ),
            _SidebarConcaveScoop(top: false, rtl: rtl, size: _concave),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 4),
      child: InkWell(
        onTap: () => _go(context),
        borderRadius: BorderRadius.circular(12),
        hoverColor: AppColors.sidebarHover,
        splashColor: AppColors.sidebarActiveSoft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: _SideItemBody(
            item: item,
            selected: false,
            label: label,
          ),
        ),
      ),
    );
  }
}

class _SideItemBody extends StatelessWidget {
  const _SideItemBody({
    required this.item,
    required this.selected,
    required this.label,
  });

  final NavDestination item;
  final bool selected;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.ink.withValues(alpha: 0.06)
                : AppColors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            selected ? item.selectedIcon : item.icon,
            size: 18,
            color: selected ? AppColors.ink : AppColors.onSidebarMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? AppColors.ink
                  : AppColors.onSidebar.withValues(alpha: 0.88),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Canvas pad + sidebar rounded overlay → concave scoop at the content join.
class _SidebarConcaveScoop extends StatelessWidget {
  const _SidebarConcaveScoop({
    required this.top,
    required this.rtl,
    required this.size,
  });

  final bool top;
  final bool rtl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = Radius.circular(size);
    final overlayRadius = top
        ? (rtl
            ? BorderRadius.only(bottomLeft: radius)
            : BorderRadius.only(bottomRight: radius))
        : (rtl
            ? BorderRadius.only(topLeft: radius)
            : BorderRadius.only(topRight: radius));
    return SizedBox(
      height: size,
      child: Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ColoredBox(
              color: AppColors.surface,
              child: SizedBox(width: size, height: size),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.sidebar,
                borderRadius: overlayRadius,
              ),
              child: SizedBox(width: size, height: size),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular cream chrome action (Goldcom-structure top controls).
class _RoundChromeAction extends StatelessWidget {
  const _RoundChromeAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.cream,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 17, color: AppColors.burgundyDeep),
          ),
        ),
      ),
    );
  }
}

/// Rounded brand tile — overlaps the home hero for depth.
class _HomeBrandTile extends StatelessWidget {
  const _HomeBrandTile();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: BrandMark(size: 26, wordmark: true),
      ),
    );
  }
}

/// WhatsApp-style liquid-glass phone tab bar (frosted cream float).
class _MobileNav extends StatelessWidget {
  const _MobileNav({
    required this.tabs,
    required this.currentIndex,
    this.showCenterAction = false,
    this.onCenterAction,
  });

  final List<NavDestination> tabs;
  final int currentIndex;
  final bool showCenterAction;
  final VoidCallback? onCenterAction;

  /// Horizontal inset of the floating capsule.
  static const double hInset = 14;
  /// Gap under the capsule (above home indicator).
  static const double bottomGap = 10;
  /// Inner tab row height (icon + label).
  static const double barHeight = 58;
  /// Extra body clearance so lists clear the float (bar + gaps).
  static const double floatClearance = barHeight + bottomGap + 18;
  static const double radius = 28;

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          hInset,
          0,
          hInset,
          bottomGap + bottomSafe,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A1A1214),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
              BoxShadow(
                color: Color(0x0F1A1214),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              // Strong frosted blur so content clearly bleeds through.
              filter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // Real glass: low-opacity cream + soft specular wash.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.white.withValues(alpha: 0.38),
                      AppColors.cream.withValues(alpha: 0.22),
                      AppColors.cream.withValues(alpha: 0.28),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.55),
                    width: 0.9,
                  ),
                ),
                child: SizedBox(
                  height: barHeight,
                  child: Row(
                    children: [
                      for (var index = 0; index < tabs.length; index++) ...[
                        // Insert center + between Shipments (1) and Trips (2)
                        // when we have the Home·Shipments·Trips·More pattern.
                        if (showCenterAction &&
                            onCenterAction != null &&
                            tabs.length >= 4 &&
                            index == 2)
                          _MobileCenterAction(
                            tooltip: context.tr('nav.dispatch'),
                            onTap: onCenterAction!,
                          ),
                        Expanded(
                          child: _MobileNavButton(
                            item: tabs[index],
                            selected: index == currentIndex,
                            onTap: () => context.go(tabs[index].path),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileCenterAction extends StatelessWidget {
  const _MobileCenterAction({
    required this.tooltip,
    required this.onTap,
  });

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: AppColors.burgundy,
            shape: const CircleBorder(),
            elevation: 2,
            shadowColor: const Color(0x401A1214),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: const SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.add_rounded, color: AppColors.cream, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileNavButton extends StatelessWidget {
  const _MobileNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavDestination item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.tr(item.shortLabelKey ?? item.labelKey);
    final fullLabel = context.tr(item.labelKey);
    // One accent for selected; muted for the rest (avoid per-route tones matching selected).
    final color = selected ? AppColors.burgundyDeep : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: fullLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.burgundySoft.withValues(alpha: 0.45),
        highlightColor: AppColors.burgundySoft.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.burgundySoft.withValues(alpha: 0.55)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  width: 52,
                  height: 28,
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 22,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

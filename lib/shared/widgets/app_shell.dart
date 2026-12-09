import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/permissions/app_permissions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import '../../core/utils/breakpoints.dart';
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

    if (desktop) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(items: items, location: location),
            Expanded(
              child: Column(
                children: [
                  _TopBar(location: location),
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
    final showAppBar = size.width >= 160;
    final showAppBarActions = size.width >= 280;
    final parent = _parentPath(location);
    final visual = PageVisuals.of(location);

    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              automaticallyImplyLeading: false,
              leadingWidth: parent == null ? 56 : 48,
              leading: parent == null
                  ? const Center(child: BrandMark(size: 32))
                  : IconButton(
                      tooltip: context.tr('common.back'),
                      onPressed: () => context.go(parent),
                      icon: Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.arrow_forward
                            : Icons.arrow_back,
                      ),
                    ),
              titleSpacing: 4,
              title: parent == null
                  ? null
                  : Row(
                      children: [
                        IconWell(icon: visual.icon, tone: visual.tone, size: IconWellSize.sm),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(_titleKey(location)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
              actions: [
                if (showAppBarActions) ...[
                  if (!session.isAccountRestricted)
                    IconButton(
                      tooltip: context.tr('nav.notifications'),
                      onPressed: () => context.go('/notifications'),
                      icon: const Icon(Icons.notifications_outlined),
                    ),
                  IconButton(
                    tooltip: context.tr('nav.language'),
                    onPressed: () => ref.read(localeControllerProvider.notifier).toggle(),
                    icon: const Icon(Icons.language),
                  ),
                ],
              ],
            )
          : null,
      body: ColoredBox(color: AppColors.surface, child: child),
      bottomNavigationBar: mobileTabs.length < 2
          ? null
          : _MobileNav(
              tabs: mobileTabs,
              currentIndex: currentIndex < 0 ? 0 : currentIndex,
            ),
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

  List<NavDestination> _mobileTabs(List<NavDestination> items) {
    final preferred = ['/dashboard', '/shipments', '/jobs', '/trucks'];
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
    final now = DateTime.now();
    final clock = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 60,
          padding: EdgeInsets.symmetric(horizontal: Breakpoints.isLarge(context) ? 28 : 18),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, size: 18, color: AppColors.muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(_desktopTitle(location)),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                              height: 1.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                clock,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => ref.read(localeControllerProvider.notifier).toggle(),
                icon: const Icon(Icons.language, size: 18),
                label: Text(context.tr('nav.language')),
              ),
              if (!ref.watch(sessionProvider).isAccountRestricted)
                IconButton(
                  tooltip: context.tr('nav.notifications'),
                  onPressed: () => context.go('/notifications'),
                  icon: Badge(
                    smallSize: 8,
                    backgroundColor: AppColors.coral,
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () => context.go('/profile'),
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: AppColors.coral,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: AppColors.onAccent,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        user?.name ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w600, height: 1.2, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 28,
          width: double.infinity,
          color: AppColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            '${context.tr('app.name').toUpperCase()}  ·  ${user?.organization?.name ?? context.tr('app.tagline')}  ·  ${context.tr(_desktopTitle(location))}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF9AE6A0),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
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
    final orgName = user?.organization?.name ?? context.tr('app.tagline');
    final orgInitials = _orgInitials(orgName);
    final sections = NavSection.values
        .map((section) => (section: section, items: items.where((item) => item.section == section).toList()))
        .where((group) => group.items.isNotEmpty)
        .toList();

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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        context.tr('app.name'),
                        style: const TextStyle(
                          color: AppColors.onSidebar,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          height: 1.1,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0x33FFFFFF)),
                        ),
                        child: Text(
                          (user?.primaryRole ?? 'PROVIDER').toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.onSidebarMuted,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0x14FFFFFF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0x18FFFFFF)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.coral,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            orgInitials,
                            style: const TextStyle(
                              color: AppColors.onAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('nav.company').toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.onSidebarMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.9,
                                ),
                              ),
                              Text(
                                orgName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.onSidebar,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 16),
                    children: [
                      for (final group in sections) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
                          child: Text(
                            context.tr(navSectionLabel(group.section)).toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.onSidebarMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              height: 1.35,
                            ),
                          ),
                        ),
                        for (final item in group.items)
                          _SideItem(
                            item: item,
                            selected: location == item.path || location.startsWith('${item.path}/'),
                          ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0x14FFFFFF)),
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
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: AppColors.coral,
                        child: Text(
                          _initialsOf(user?.name ?? ''),
                          style: const TextStyle(
                            color: AppColors.onAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          user?.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.onSidebarMuted, fontSize: 12),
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
    );
  }

  String _orgInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MX';
    if (parts.length == 1) {
      final s = parts.first;
      return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  String _initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'MX';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({required this.item, required this.selected});

  final NavDestination item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: InkWell(
        onTap: () {
          context.go(item.path);
          if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
            Navigator.of(context).pop();
          }
        },
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.coral : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 18,
                color: selected ? AppColors.onAccent : AppColors.onSidebarMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(item.labelKey),
                  style: TextStyle(
                    color: selected ? AppColors.onAccent : AppColors.onSidebarMuted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.tabs, required this.currentIndex});

  final List<NavDestination> tabs;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (var index = 0; index < tabs.length; index++)
                Expanded(
                  child: _MobileNavButton(
                    item: tabs[index],
                    selected: index == currentIndex,
                    onTap: () => context.go(tabs[index].path),
                  ),
                ),
            ],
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
    final color = selected ? AppColors.coralDeep : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: fullLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected ? AppColors.coralSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SizedBox(
                  width: 56,
                  height: 32,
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
                  fontSize: 12,
                  height: 1.2,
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

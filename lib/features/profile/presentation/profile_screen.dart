import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/page_header.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    _name = TextEditingController(text: user?.name ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final locale = ref.watch(localeControllerProvider);
    final locked = !session.canOperate;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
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
                title: context.tr('profile.titleShort'),
                countLabel: context.tr('profile.title'),
                description: context.tr('profile.listDescription'),
                chrome: const GradientHeaderChrome(),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (locked) ...[
                    const PendingReviewBanner(),
                    const SizedBox(height: 12),
                  ],
                  MoveSectionCard(
                    title: context.tr('profile.title'),
                    child: Column(
                      children: [
                        AppTextField(
                          label: context.tr('auth.name'),
                          controller: _name,
                          required: true,
                          enabled: !locked,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: context.tr('auth.phone'),
                          controller: _phone,
                          enabled: !locked,
                        ),
                        const SizedBox(height: 4),
                        MoveInfoRow(
                          label: context.tr('auth.email'),
                          value: session.user?.email ?? '—',
                          icon: Icons.mail_outline,
                        ),
                        MoveInfoRow(
                          label: context.tr('users.roles'),
                          value: session.user?.primaryRole ?? '—',
                          icon: Icons.shield_outlined,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Icon(
                                Icons.apartment_outlined,
                                size: 18,
                                color: isDark
                                    ? AppColors.onSidebarMuted
                                    : AppColors.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  context.tr('profile.organizationStatus'),
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.onSidebarMuted
                                        : AppColors.muted,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              StatusPill(
                                status: session.user?.organization?.status,
                              ),
                            ],
                          ),
                        ),
                        if (!locked) ...[
                          const SizedBox(height: 12),
                          PrimaryActionButton(
                            label: context.tr('profile.update'),
                            icon: Icons.save_outlined,
                            onPressed: _loading
                                ? null
                                : () async {
                                    setState(() => _loading = true);
                                    try {
                                      final user = await ref
                                          .read(authRepositoryProvider)
                                          .updateMe(
                                            name: _name.text.trim(),
                                            phone: _phone.text.trim(),
                                            locale: locale.languageCode,
                                          );
                                      ref
                                          .read(sessionProvider.notifier)
                                          .updateUser(user);
                                      if (context.mounted) {
                                        showAppSnack(
                                          context,
                                          context.tr('profile.updated'),
                                        );
                                      }
                                    } on ApiException catch (error) {
                                      if (context.mounted) {
                                        showAppSnack(context, error.message);
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _loading = false);
                                      }
                                    }
                                  },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  MoveSectionCard(
                    title: context.tr('profile.language'),
                    child: Row(
                      children: [
                        _LangChip(
                          label: context.tr('common.english'),
                          selected: locale.languageCode == 'en',
                          onTap: () => ref
                              .read(localeControllerProvider.notifier)
                              .setLocale(const Locale('en')),
                        ),
                        const SizedBox(width: 8),
                        _LangChip(
                          label: context.tr('common.arabic'),
                          selected: locale.languageCode == 'ar',
                          onTap: () => ref
                              .read(localeControllerProvider.notifier)
                              .setLocale(const Locale('ar')),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? HomeV2Tokens.brand
          : (isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isDark
                      ? const Color(0x33FFFFFF)
                      : const Color(0xFFE5E0DA)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? AppColors.white
                  : (isDark ? AppColors.cream : AppColors.ink),
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

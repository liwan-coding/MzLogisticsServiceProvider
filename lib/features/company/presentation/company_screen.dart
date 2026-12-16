import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../shared/models/organization.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/page_header.dart';
import '../../documents/presentation/required_documents_section.dart';

final organizationProvider =
    FutureProvider.autoDispose.family<Organization, int>((ref, int id) async {
  return await ref.watch(organizationRepositoryProvider).show(id);
});

class CompanyScreen extends ConsumerStatefulWidget {
  const CompanyScreen({super.key});

  @override
  ConsumerState<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends ConsumerState<CompanyScreen> {
  final _name = TextEditingController();
  final _nameAr = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _cr = TextEditingController();
  final _tax = TextEditingController();
  var _hydrated = false;
  var _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _nameAr.dispose();
    _email.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    _cr.dispose();
    _tax.dispose();
    super.dispose();
  }

  void _hydrate(Organization org) {
    if (_hydrated) {
      return;
    }
    _hydrated = true;
    _name.text = org.name ?? '';
    _nameAr.text = org.nameAr ?? '';
    _email.text = org.email ?? '';
    _phone.text = org.phone ?? '';
    _city.text = org.city ?? '';
    _address.text = org.address ?? '';
    _cr.text = org.commercialRegister ?? '';
    _tax.text = org.taxNumber ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.companyManage) ||
        session.user?.organizationId == null) {
      return const NoPermissionState();
    }
    final id = session.user!.organizationId!;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);

    return AsyncBody(
      value: ref.watch(organizationProvider(id)),
      onRetry: () => ref.invalidate(organizationProvider(id)),
      builder: (org) {
        _hydrate(org);
        final locked = !session.canOperate;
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
                    title: context.tr('company.titleShort'),
                    countLabel: context.tr('company.title'),
                    description: context.tr('company.listDescription'),
                    chrome: const GradientHeaderChrome(),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        children: [
                          StatusPill(status: org.status),
                          const Spacer(),
                        ],
                      ),
                      if (locked) ...[
                        const SizedBox(height: 12),
                        const PendingReviewBanner(),
                      ],
                      const SizedBox(height: 16),
                      MoveSectionCard(
                        title: context.tr('company.settings'),
                        child: Column(
                          children: [
                            AppTextField(
                              label: context.tr('auth.companyName'),
                              controller: _name,
                              required: true,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('company.nameAr'),
                              controller: _nameAr,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('common.email'),
                              controller: _email,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('common.phone'),
                              controller: _phone,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('common.city'),
                              controller: _city,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('common.address'),
                              controller: _address,
                              maxLines: 3,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('auth.commercialRegister'),
                              controller: _cr,
                              enabled: !locked,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: context.tr('common.taxNumber'),
                              controller: _tax,
                              enabled: !locked,
                            ),
                            if (!locked) ...[
                              const SizedBox(height: 16),
                              PrimaryActionButton(
                                label: context.tr('common.save'),
                                icon: Icons.save_outlined,
                                onPressed: _loading
                                    ? null
                                    : () async {
                                        setState(() => _loading = true);
                                        try {
                                          final updated = await ref
                                              .read(
                                                organizationRepositoryProvider,
                                              )
                                              .update(id, {
                                            'name': _name.text.trim(),
                                            'name_ar': _nameAr.text.trim(),
                                            'email': _email.text.trim(),
                                            'phone': _phone.text.trim(),
                                            'city': _city.text.trim(),
                                            'address': _address.text.trim(),
                                            'commercial_register':
                                                _cr.text.trim(),
                                            'tax_number': _tax.text.trim(),
                                          });
                                          final user = session.user
                                              ?.copyWith(organization: updated);
                                          if (user != null) {
                                            ref
                                                .read(sessionProvider.notifier)
                                                .updateUser(user);
                                          }
                                          ref.invalidate(
                                            organizationProvider(id),
                                          );
                                          if (context.mounted) {
                                            showAppSnack(
                                              context,
                                              context.tr('company.updated'),
                                            );
                                          }
                                        } on ApiException catch (error) {
                                          if (context.mounted) {
                                            showAppSnack(
                                              context,
                                              error.message,
                                            );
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
                        title: context.tr('documents.requiredTitle'),
                        child: RequiredDocumentsSection(
                          types: const ['commercial_license'],
                          documents: org.documents,
                          canUpload: true,
                          showHeading: false,
                          onUpload: (type, bytes, filename) async {
                            await ref
                                .read(organizationRepositoryProvider)
                                .uploadDocument(
                                  organizationId: id,
                                  type: type,
                                  bytes: bytes,
                                  filename: filename,
                                );
                            ref.invalidate(organizationProvider(id));
                            if (context.mounted) {
                              showAppSnack(
                                context,
                                context.tr('documents.uploaded'),
                              );
                            }
                          },
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

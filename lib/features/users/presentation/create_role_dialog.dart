import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/access_role.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/phone_sheet.dart';

Future<AccessRole?> showCreateRoleDialog(
  BuildContext context,
  WidgetRef ref, {
  required List<String> permissions,
}) async {
  final name = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final selected = <String>{AppPermissions.dashboardView};
  final groups = _visibleGroups(permissions);
  var saving = false;

  final created = await showAdaptiveFormSurface<AccessRole>(
    context: context,
    title: context.tr('users.createRole'),
    body: (ctx, setState) {
      return Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.tr('users.createRoleHint'),
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: ctx.tr('users.roleNameLabel'),
              controller: name,
              required: true,
              validator: (value) => AppValidators.required(
                value,
                ctx.tr('validation.required'),
              ),
            ),
            const SizedBox(height: 16),
            for (final group in groups) ...[
              _CreatePermissionGroup(
                group: group,
                selected: selected,
                onToggle: (permission) {
                  setState(() {
                    if (selected.contains(permission)) {
                      selected.remove(permission);
                    } else {
                      selected.add(permission);
                    }
                  });
                },
                onToggleGroup: () {
                  setState(() {
                    final allOn = group.keys.every(selected.contains);
                    if (allOn) {
                      selected.removeAll(group.keys);
                    } else {
                      selected.addAll(group.keys);
                    }
                  });
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      );
    },
    actions: (ctx, setState) => [
      OutlinedButton(
        onPressed: saving ? null : () => Navigator.pop(ctx),
        child: Text(ctx.tr('common.cancel')),
      ),
      FilledButton(
        onPressed: saving
            ? null
            : () async {
                if (!formKey.currentState!.validate() || selected.isEmpty) {
                  if (selected.isEmpty && ctx.mounted) {
                    showAppSnack(
                      ctx,
                      ctx.tr('users.permissionsRequired'),
                    );
                  }
                  return;
                }
                setState(() => saving = true);
                try {
                  final role = await ref.read(roleRepositoryProvider).create(
                        name: name.text.trim(),
                        permissions: selected.toList(),
                      );
                  if (ctx.mounted) {
                    Navigator.pop(ctx, role);
                  }
                } on ApiException catch (error) {
                  if (ctx.mounted) {
                    setState(() => saving = false);
                    showAppSnack(ctx, error.message);
                  }
                }
              },
        style: FilledButton.styleFrom(
          backgroundColor: HomeV2Tokens.brand,
          foregroundColor: AppColors.white,
        ),
        child: Text(ctx.tr('common.save')),
      ),
    ],
  );
  name.dispose();
  return created;
}

List<PermissionGroup> _visibleGroups(List<String> permissions) {
  final allowed = permissions.toSet();
  return AppPermissions.visibleGroups()
      .map(
        (group) => PermissionGroup(
          id: group.id,
          keys: allowed.isEmpty
              ? group.keys
              : group.keys.where(allowed.contains).toList(),
        ),
      )
      .where((group) => group.keys.isNotEmpty)
      .toList();
}

class _CreatePermissionGroup extends StatelessWidget {
  const _CreatePermissionGroup({
    required this.group,
    required this.selected,
    required this.onToggle,
    required this.onToggleGroup,
  });

  final PermissionGroup group;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleGroup;

  @override
  Widget build(BuildContext context) {
    final allOn = group.keys.every(selected.contains);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggleGroup,
            child: Row(
              children: [
                Icon(
                  allOn
                      ? Icons.check_box_rounded
                      : Icons.indeterminate_check_box_outlined,
                  size: 18,
                  color: allOn ? HomeV2Tokens.brand : AppColors.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(AppPermissions.groupLabelKey(group.id)),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final permission in group.keys)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: HomeV2Tokens.brand,
              value: selected.contains(permission),
              onChanged: (_) => onToggle(permission),
              title: Text(
                context.tr(AppPermissions.permissionLabelKey(permission)),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

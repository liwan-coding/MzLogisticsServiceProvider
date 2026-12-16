import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/settlement.dart';
import '../../../shared/models/wallet.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/phone_sheet.dart';

Future<Settlement?> showRequestWithdrawalDialog(
  BuildContext context,
  WidgetRef ref, {
  required Wallet wallet,
}) async {
  final formKey = GlobalKey<FormState>();
  final available = wallet.availableBalance;
  final amount = TextEditingController(
    text: available > 0 ? available.toStringAsFixed(3) : '',
  );
  var submitting = false;

  String? validateAmount(BuildContext ctx, String? value) {
    final requiredError =
        AppValidators.required(value, ctx.tr('validation.required'));
    if (requiredError != null) return requiredError;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < 0.001) {
      return ctx.tr('finance.withdrawInvalidAmount');
    }
    if (parsed > available + 0.0005) {
      return ctx.tr('finance.withdrawExceedsAvailable');
    }
    return null;
  }

  final result = await showAdaptiveFormSurface<Settlement>(
    context: context,
    title: context.tr('finance.withdrawTitle'),
    body: (ctx, setState) {
      final locale = Localizations.localeOf(ctx).languageCode;
      final canSubmit = available >= 0.001 && !submitting;
      return Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.tr('finance.withdrawHint'),
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            Text(
              ctx.tr(
                'finance.withdrawAvailable',
                {
                  'amount': Formatters.money(
                    available,
                    currency: wallet.currency,
                    locale: locale,
                  ),
                },
              ),
              style: Theme.of(ctx)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: ctx.tr('finance.withdrawAmount'),
              controller: amount,
              required: true,
              enabled: canSubmit,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              validator: (value) => validateAmount(ctx, value),
              hint: ctx.tr('finance.withdrawAmountHint'),
            ),
            if (available < 0.001) ...[
              const SizedBox(height: 8),
              Text(
                ctx.tr('finance.withdrawNoneAvailable'),
                style: const TextStyle(color: AppColors.danger, height: 1.4),
              ),
            ],
          ],
        ),
      );
    },
    actions: (ctx, setState) {
      final canSubmit = available >= 0.001 && !submitting;
      return [
        OutlinedButton(
          onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
          child: Text(ctx.tr('common.cancel')),
        ),
        FilledButton(
          onPressed: !canSubmit
              ? null
              : () async {
                  if (!(formKey.currentState?.validate() ?? false)) {
                    return;
                  }
                  final parsed = double.tryParse(amount.text.trim());
                  if (parsed == null) return;
                  setState(() => submitting = true);
                  try {
                    final settlement = await ref
                        .read(financeRepositoryProvider)
                        .requestWithdrawal(amount: parsed);
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop(settlement);
                    }
                  } on ApiException catch (error) {
                    if (!ctx.mounted) return;
                    setState(() => submitting = false);
                    showAppSnack(
                      ctx,
                      error.firstFieldError('amount') ??
                          (error.message == 'network'
                              ? ctx.tr('common.networkError')
                              : error.message),
                    );
                  }
                },
          style: FilledButton.styleFrom(
            backgroundColor: HomeV2Tokens.brand,
            foregroundColor: AppColors.white,
          ),
          child: submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : Text(ctx.tr('finance.withdrawSubmit')),
        ),
      ];
    },
  );
  amount.dispose();
  return result;
}

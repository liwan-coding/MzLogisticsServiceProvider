import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import 'phone_list.dart';

/// Phone/desktop adaptive form surface (sheet vs dialog) with live actions.
Future<T?> showAdaptiveFormSurface<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext context, void Function(VoidCallback) setState) body,
  required List<Widget> Function(BuildContext context, void Function(VoidCallback) setState) actions,
  bool barrierDismissible = false,
}) {
  Widget buildSurface(BuildContext surfaceContext, void Function(VoidCallback) setState) {
    return body(surfaceContext, setState);
  }

  if (!isPhoneLayout(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(child: buildSurface(dialogContext, setState)),
              ),
              actions: actions(dialogContext, setState),
            );
          },
        );
      },
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: barrierDismissible,
    enableDrag: barrierDismissible,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
          final actionWidgets = actions(sheetContext, setState);
          return Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * 0.94,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: sheetContext.tr('common.close'),
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: buildSurface(sheetContext, setState),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: Row(
                        children: [
                          for (var i = 0; i < actionWidgets.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(child: actionWidgets[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Phone: full-height modal sheet. Wider: centered dialog shell.
Future<T?> showPhoneSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
  List<Widget> Function(BuildContext sheetContext)? actions,
  bool barrierDismissible = true,
}) {
  if (!isPhoneLayout(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(child: builder(dialogContext)),
          ),
          actions: actions?.call(dialogContext) ??
              [
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(dialogContext.tr('common.close')),
                ),
              ],
        );
      },
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: barrierDismissible,
    enableDrag: barrierDismissible,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) {
      final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final actionsList = actions?.call(sheetContext) ??
          [
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: Text(sheetContext.tr('common.close')),
            ),
          ];
      return Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.92,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: sheetContext.tr('common.close'),
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: builder(sheetContext),
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Directionality(
                    textDirection: Directionality.of(sheetContext),
                    child: Row(
                      children: [
                        for (var i = 0; i < actionsList.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: actionsList[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

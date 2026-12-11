import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import 'info_grid.dart';
import 'phone_sheet.dart';

Future<void> showRecordDetails(
  BuildContext context, {
  required String title,
  required List<InfoField> fields,
  VoidCallback? onEdit,
  Widget? extra,
}) {
  return showPhoneSheet<void>(
    context: context,
    title: title,
    barrierDismissible: false,
    builder: (sheetContext) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoGrid(fields: fields),
          if (extra != null) ...[
            const SizedBox(height: 16),
            extra,
          ],
        ],
      );
    },
    actions: (sheetContext) => [
      if (onEdit != null)
        OutlinedButton(
          onPressed: () {
            Navigator.pop(sheetContext);
            WidgetsBinding.instance.addPostFrameCallback((_) => onEdit());
          },
          child: Text(sheetContext.tr('common.edit')),
        ),
      FilledButton(
        onPressed: () => Navigator.pop(sheetContext),
        child: Text(sheetContext.tr('common.close')),
      ),
    ],
  );
}

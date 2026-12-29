import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import 'auth_primary_button.dart';
import 'sensitive_data_consent_card.dart';

Future<bool> showAuthSensitiveDataConsentSheet(BuildContext context) async {
  final colors = context.colors;
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.surface,
    barrierColor: colors.scrim,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
    builder: (_) => const _AuthSensitiveDataConsentSheet(),
  );

  return result ?? false;
}

class _AuthSensitiveDataConsentSheet extends StatefulWidget {
  const _AuthSensitiveDataConsentSheet();

  @override
  State<_AuthSensitiveDataConsentSheet> createState() =>
      _AuthSensitiveDataConsentSheetState();
}

class _AuthSensitiveDataConsentSheetState
    extends State<_AuthSensitiveDataConsentSheet> {
  bool accepted = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height * 0.86;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: availableHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.xxl + bottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.borderSubtle,
                borderRadius: AppRadius.pillAll,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: SensitiveDataConsentCard(
                  accepted: accepted,
                  onChanged: (value) => setState(() => accepted = value),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthPrimaryButton(
              label: 'LI E CONCORDO',
              isLoading: false,
              onPressed: accepted
                  ? () => Navigator.of(context).pop(true)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

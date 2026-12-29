import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import 'transactions_design.dart';

class TransactionsHeader extends StatelessWidget {
  const TransactionsHeader({
    super.key,
    required this.monthLabel,
    this.onPrevious,
    this.onNext,
  });

  final String monthLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    final monthButtonStyle = IconButton.styleFrom(
      foregroundColor: design.ink,
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
    );

    return Column(
      children: [
        Row(
          children: [
            design.icon(
              AppIcons.receipt,
              design.neutral,
              design.primary,
              iconSize: 22,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Transações', style: design.headline),
                  Text(monthLabel, style: design.body),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DecoratedBox(
          decoration: design.panel(radius: AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Mês anterior',
                  onPressed: onPrevious,
                  style: monthButtonStyle,
                  icon: const AppIcon(
                    AppIcons.chevronLeft,
                    size: AppIconSize.md,
                  ),
                ),
                Expanded(
                  child: Text(
                    monthLabel,
                    textAlign: TextAlign.center,
                    style: design.title,
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo mês',
                  onPressed: onNext,
                  style: monthButtonStyle,
                  icon: const AppIcon(
                    AppIcons.chevronRight,
                    size: AppIconSize.md,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

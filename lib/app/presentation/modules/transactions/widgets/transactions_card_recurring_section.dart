import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../transactions_controller.dart';
import 'transactions_day_group_section.dart';

class TransactionsCardRecurringSection extends StatelessWidget {
  const TransactionsCardRecurringSection({
    super.key,
    required this.groups,
    required this.transactionCount,
    required this.isExpanded,
    required this.amountFormat,
    required this.onToggleExpanded,
    required this.onTransactionTap,
  });

  final List<TransactionsDayGroup> groups;
  final int transactionCount;
  final bool isExpanded;
  final NumberFormat amountFormat;
  final VoidCallback onToggleExpanded;
  final ValueChanged<TransactionEntity> onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final verticalGap = Responsive.vp(context, 2.0).clamp(14.0, 16.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: colors.surfaceSubtle,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: colors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: AppRadius.lgAll,
            onTap: onToggleExpanded,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.hp(context, 4).clamp(14.0, 16.0),
                vertical: Responsive.vp(context, 1.7).clamp(12.0, 14.0),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.purpleSoft,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: AppIcon(
                      AppIcons.creditCard,
                      color: colors.onPurpleSoft,
                      size: AppIconSize.md,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cartao e recorrentes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$transactionCount ${transactionCount == 1 ? 'transacao' : 'transacoes'} no topo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: AppMotion.normal,
                    curve: AppMotion.standard,
                    child: AppIcon(
                      AppIcons.keyboardArrowDown,
                      color: colors.textSecondary,
                      size: AppIconSize.xl,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: AppMotion.normal,
          curve: AppMotion.standard,
          child: isExpanded
              ? Padding(
                  padding: EdgeInsets.only(top: verticalGap),
                  child: Column(
                    children: [
                      for (var index = 0; index < groups.length; index++) ...[
                        TransactionsDayGroupSection(
                          group: groups[index],
                          amountFormat: amountFormat,
                          onTransactionTap: (entry) =>
                              onTransactionTap(entry.transaction),
                        ),
                        if (index != groups.length - 1)
                          SizedBox(
                            height: Responsive.vp(
                              context,
                              2.2,
                            ).clamp(16.0, 18.0),
                          ),
                      ],
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

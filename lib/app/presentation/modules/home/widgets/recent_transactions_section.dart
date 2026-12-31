import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../home_controller.dart';
import 'home_design.dart';
import 'finance_tour.dart';

class RecentTransactionsSection extends GetView<HomeController> {
  const RecentTransactionsSection({
    super.key,
    required this.onViewAllTransactions,
  });

  final VoidCallback onViewAllTransactions;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Obx(() {
      final transactions = controller.ultimasTransacoes.take(5).toList();
      final visible = controller.isBalanceVisible.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          HomeSectionHeading(
            'Últimas transações',
            key: FinanceTourScope.maybeOf(context)?.targets.recent,
            action: 'Ver todas',
            onPressed: onViewAllTransactions,
          ),
          if (transactions.isEmpty)
            homeEmpty(
              design,
              'Nenhuma transação registrada',
              AppIcons.swapHoriz,
              colors.surfaceMuted,
              colors.textSecondary,
              title: 'Últimas transações',
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: design.panel(
                radius: AppRadius.md,
                color: colors.surfaceSubtle,
              ),
              child: Column(
                children: [
                  for (final (index, transaction) in transactions.indexed) ...[
                    if (index != 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: colors.borderSubtle,
                      ),
                    _row(design, colors, transaction, visible),
                  ],
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _row(
    HomeDesign design,
    AppColorTokens colors,
    TransactionEntity transaction,
    bool visible,
  ) {
    final income = transaction.type == TransactionType.income;
    final date = DateFormat('dd/MM/yyyy').format(transaction.transactionDate);
    final category = transaction.categoryName ?? 'Sem categoria';
    final icon = AppIcons.fromCategoryKey(
      transaction.categoryIcon,
      label: category,
      isIncome: income,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          homeIcon(
            icon,
            income ? colors.positiveSoft : colors.negativeSoft,
            income ? colors.onPositiveSoft : colors.onNegativeSoft,
            radius: AppRadius.sm,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: design.labelLarge,
                ),
                Text('$category • $date', style: design.body),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 128),
            child: Text(
              visible
                  ? '${income ? '+' : '-'} ${design.money(transaction.amount.abs(), true)}'
                  : design.money(0, false),
              textAlign: TextAlign.end,
              style: design.labelLarge.copyWith(
                color: income ? colors.positive : colors.negative,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

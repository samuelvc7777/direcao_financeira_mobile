import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import 'transactions_design.dart';

class TransactionsSummaryCards extends StatelessWidget {
  const TransactionsSummaryCards({
    super.key,
    required this.incomeAmount,
    required this.expenseAmount,
    required this.hasIncome,
    required this.hasExpense,
    this.isLoading = false,
  });

  final String incomeAmount;
  final String expenseAmount;
  final bool hasIncome;
  final bool hasExpense;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: _SummaryMetric(
            label: 'Entradas',
            value: hasIncome ? '+ $incomeAmount' : incomeAmount,
            icon: Icons.arrow_downward,
            color: design.income,
            fill: design.incomeFill,
            isLoading: isLoading,
          ),
        ),
        Expanded(
          child: _SummaryMetric(
            label: 'Saídas',
            value: hasExpense ? '− $expenseAmount' : expenseAmount,
            icon: Icons.arrow_upward,
            color: design.expense,
            fill: design.expenseFill,
            isLoading: isLoading,
          ),
        ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.fill,
    required this.isLoading,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color fill;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: design.dark
            ? Color.alphaBlend(
                AppColors.deepNavy.withValues(alpha: 0.72),
                AppColors.midnight,
              )
            : design.neutral.withValues(alpha: 0.54),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 4,
            children: [
              Expanded(
                child: isLoading
                    ? const FilteredDataLoadingLine(width: 56, height: 12)
                    : Text(label, style: design.label),
              ),
              if (isLoading)
                const FilteredDataLoadingLine(width: 24, height: 24)
              else
                design.icon(
                  icon,
                  fill,
                  color,
                  size: 24,
                  iconSize: 16,
                  radius: 8,
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(24),
            child: isLoading
                ? const Align(
                    alignment: Alignment.centerLeft,
                    child: FilteredDataLoadingLine(width: 90, height: 18),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, style: design.heading),
                  ),
          ),
        ],
      ),
    );
  }
}

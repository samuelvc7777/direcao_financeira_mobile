import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../transactions_controller.dart';
import 'transactions_design.dart';

class TransactionsFilterTabs extends StatelessWidget {
  const TransactionsFilterTabs({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    this.isLoading = false,
  });

  final TransactionsFilter selectedFilter;
  final ValueChanged<TransactionsFilter> onFilterChanged;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: design.neutral,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: design.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          children: [
            for (final filter in TransactionsFilter.values)
              Expanded(child: _buildTab(design, filter)),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(TransactionsDesign design, TransactionsFilter filter) {
    final selected = filter == selectedFilter;
    final tokens = design.tokens;
    final (selectedFill, selectedBorder, selectedInk) = switch (filter) {
      TransactionsFilter.all => (
        tokens.surface,
        tokens.borderSubtle,
        tokens.textPrimary,
      ),
      TransactionsFilter.income => (
        tokens.positiveSoft,
        tokens.positive.withValues(alpha: 0.3),
        tokens.onPositiveSoft,
      ),
      TransactionsFilter.expense => (
        tokens.negativeSoft,
        tokens.negative.withValues(alpha: 0.3),
        tokens.onNegativeSoft,
      ),
    };

    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? selectedFill : tokens.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll,
          side: selected
              ? BorderSide(color: selectedBorder)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : () => onFilterChanged(filter),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.md,
            ),
            child: Text(
              filter.label,
              textAlign: TextAlign.center,
              style: design.label.copyWith(
                color: selected ? selectedInk : design.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

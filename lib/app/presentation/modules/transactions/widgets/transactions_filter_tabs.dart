import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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
        color: design.dark
            ? Colors.black.withValues(alpha: 0.58)
            : design.neutral.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: design.dark
              ? Colors.white.withValues(alpha: 0.08)
              : design.outline.withValues(alpha: 0.42),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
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
    final accent = switch (filter) {
      TransactionsFilter.all => AppColors.royalBlue,
      TransactionsFilter.income => AppColors.emerald,
      TransactionsFilter.expense => AppColors.rose,
    };
    final radius = BorderRadius.circular(8);

    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? accent.withValues(alpha: design.dark ? 0.18 : 0.12)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: accent.withValues(alpha: design.dark ? 0.36 : 0.28),
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : () => onFilterChanged(filter),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Text(
              filter.label,
              textAlign: TextAlign.center,
              style: design.label.copyWith(
                color: selected ? accent : design.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

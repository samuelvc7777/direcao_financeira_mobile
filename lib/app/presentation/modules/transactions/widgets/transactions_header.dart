import 'package:flutter/material.dart';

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    return Column(
      children: [
        Row(
          children: [
            design.icon(
              Icons.receipt_long_outlined,
              design.primary.withValues(alpha: 0.12),
              design.primary,
              iconSize: 22,
            ),
            const SizedBox(width: 12),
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
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: design.panel(radius: 12),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Mês anterior',
                  onPressed: onPrevious,
                  style: monthButtonStyle,
                  icon: const Icon(Icons.chevron_left, size: 20),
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
                  icon: const Icon(Icons.chevron_right, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

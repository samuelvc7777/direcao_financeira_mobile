import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import 'transactions_design.dart';

class TransactionsEmptyState extends StatelessWidget {
  const TransactionsEmptyState({super.key, required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: design.panel(color: design.low),
      child: Column(
        children: [
          design.icon(
            AppIcons.receipt,
            design.tokens.purpleSoft,
            design.tokens.onPurpleSoft,
            size: 48,
            iconSize: AppIconSize.lg,
            radius: AppRadius.lg,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isFiltered
                ? 'Nenhuma transação neste filtro'
                : 'Nenhuma transação nesse período',
            textAlign: TextAlign.center,
            style: design.text(16, 22),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isFiltered
                ? 'Selecione outro filtro para ver os lançamentos deste mês.'
                : 'Quando você registrar entradas, saídas ou compras no cartão neste mês, elas aparecerão aqui.',
            textAlign: TextAlign.center,
            style: design.body,
          ),
        ],
      ),
    );
  }
}

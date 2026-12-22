import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'transactions_design.dart';

class TransactionsEmptyState extends StatelessWidget {
  const TransactionsEmptyState({super.key, required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: design.panel(color: design.low),
      child: Column(
        children: [
          design.icon(
            Icons.receipt_long_outlined,
            design.neutral,
            AppColors.violet,
            size: 48,
            iconSize: 24,
            radius: 24,
          ),
          const SizedBox(height: 12),
          Text(
            isFiltered
                ? 'Nenhuma transação neste filtro'
                : 'Nenhuma transação nesse período',
            textAlign: TextAlign.center,
            style: design.text(16, 22),
          ),
          const SizedBox(height: 4),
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

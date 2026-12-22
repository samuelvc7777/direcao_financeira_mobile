import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/transaction_entity.dart';
import '../home_controller.dart';
import 'home_design.dart';

class RecentTransactionsSection extends GetView<HomeController> {
  const RecentTransactionsSection({
    super.key,
    required this.onViewAllTransactions,
  });

  final VoidCallback onViewAllTransactions;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Obx(() {
      final transactions = controller.ultimasTransacoes.take(5).toList();
      final visible = controller.isBalanceVisible.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HomeSectionHeading(
            'Últimas transações',
            action: 'Ver todas',
            onPressed: onViewAllTransactions,
          ),
          if (transactions.isEmpty)
            homeEmpty(
              design,
              'Nenhuma transação registrada',
              Icons.swap_horiz,
              design.container,
              design.muted,
              title: 'Últimas transações',
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 17),
              decoration: design.panel(radius: 20),
              child: Column(
                children: [
                  for (final (index, transaction) in transactions.indexed) ...[
                    if (index != 0)
                      Divider(height: 1, thickness: 1, color: design.outline),
                    _row(design, transaction, visible),
                  ],
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _row(HomeDesign design, TransactionEntity transaction, bool visible) {
    final income = transaction.type == TransactionType.income;
    final date = DateFormat('dd/MM/yyyy').format(transaction.transactionDate);
    final category = transaction.categoryName ?? 'Sem categoria';
    final icon = switch (transaction.categoryIcon) {
      'directions_car' => Icons.directions_car_outlined,
      'local_gas_station' => Icons.local_gas_station_outlined,
      'restaurant' => Icons.restaurant,
      'build' => Icons.build_outlined,
      _ => switch (category.toLowerCase()) {
        'combustível' => Icons.local_gas_station_outlined,
        'alimentação' => Icons.restaurant,
        'manutenção' => Icons.build_outlined,
        'ganhos app' => Icons.directions_car_outlined,
        _ => income ? Icons.payments_outlined : Icons.arrow_upward,
      },
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          homeIcon(
            icon,
            income ? design.income : design.error,
            income ? design.onIncome : design.onError,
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
                color: income
                    ? design.tone(0xff006c49, 0xff4edea3)
                    : design.tone(0xffbc0b3b, 0xffffb2b7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

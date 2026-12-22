import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/transaction_entity.dart';
import '../../../../routes/app_pages.dart';
import 'transaction_form_theme.dart';

class TransactionTypeSelectorSheet extends StatelessWidget {
  const TransactionTypeSelectorSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = transactionFormTheme(context);
    final colors = theme.colorScheme;
    return Theme(
      data: theme,
      child: Material(
        color: colors.formSheetSurface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nova transação',
                            style: transactionFormTitle.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'O que deseja registrar?',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 14,
                              height: 20 / 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      tooltip: 'Fechar',
                      style: IconButton.styleFrom(
                        backgroundColor: colors.brightness == Brightness.dark
                            ? colors.surfaceContainer
                            : colors.surfaceContainerLow,
                        foregroundColor: colors.onSurfaceVariant,
                      ),
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _Option(
                          kind: TransactionFormKind.expense,
                          subtitle: 'Despesa ou pagamento',
                          onTap: () => _open(
                            AppRoutes.transactionExpense,
                            TransactionType.expense,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Option(
                          kind: TransactionFormKind.income,
                          subtitle: 'Ganho ou recebimento',
                          onTap: () => _open(
                            AppRoutes.transactionIncome,
                            TransactionType.income,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Option(
                  kind: TransactionFormKind.purchase,
                  subtitle: 'Lançamento à vista ou parcelado na fatura',
                  onTap: () => _open(AppRoutes.transactionCreditCard),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(String route, [TransactionType? type]) {
    Get.back();
    Get.toNamed(route, arguments: type);
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.kind,
    required this.subtitle,
    required this.onTap,
  });

  final TransactionFormKind kind;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final purchase = kind == TransactionFormKind.purchase;
    final badge = CircleAvatar(
      radius: 22,
      backgroundColor: kind.container(colors),
      foregroundColor: kind.accent(colors),
      child: Icon(kind.icon, size: 24),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          purchase ? 'Compra no cartão' : kind.title,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 16,
            height: 22 / 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: transactionFormCaption.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Material(
      color: colors.brightness == Brightness.dark
          ? colors.surfaceContainer
          : colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: purchase
              ? Row(
                  children: [
                    badge,
                    const SizedBox(width: 12),
                    Expanded(child: text),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.chevron_right,
                      color: colors.onSurfaceVariant,
                      size: 20,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [badge, const SizedBox(height: 12), text],
                ),
        ),
      ),
    );
  }
}

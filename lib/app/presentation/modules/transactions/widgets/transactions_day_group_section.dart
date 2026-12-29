import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../transactions_controller.dart';
import 'transactions_design.dart';

class TransactionsDayGroupSection extends StatelessWidget {
  const TransactionsDayGroupSection({
    super.key,
    required this.group,
    required this.amountFormat,
    required this.onTransactionTap,
  });

  final TransactionsDayGroup group;
  final NumberFormat amountFormat;
  final ValueChanged<DisplayedTransactionEntry> onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(formatTransactionDay(group.date), style: design.label),
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: design.outline),
            borderRadius: AppRadius.lgAll,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.lgAll,
            child: Column(
              children: [
                for (final (index, entry) in group.transactions.indexed) ...[
                  if (index > 0)
                    Divider(height: 1, thickness: 1, color: design.outline),
                  Material(
                    color: design.dark
                        ? (entry.transaction.type == TransactionType.expense
                                  ? design.expense
                                  : design.income)
                              .withValues(alpha: 0.05)
                        : design.surface,
                    child: InkWell(
                      onTap: () => onTransactionTap(entry),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: TransactionDisplayContent(
                          entry: entry,
                          amountFormat: amountFormat,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

String formatTransactionDay(DateTime date) {
  final now = DateTime.now();
  final day = DateUtils.dateOnly(date);
  final today = DateUtils.dateOnly(now);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final dateLabel = DateFormat('dd/MM/yyyy', 'pt_BR').format(date);
  if (day == today) return 'Hoje, $dateLabel';
  if (day == yesterday) return 'Ontem, $dateLabel';

  final weekday = DateFormat('EEEE', 'pt_BR').format(date);
  return '${weekday[0].toUpperCase()}${weekday.substring(1)}, $dateLabel';
}

class TransactionDisplayContent extends StatelessWidget {
  const TransactionDisplayContent({
    super.key,
    required this.entry,
    required this.amountFormat,
    this.compact = false,
  });

  final DisplayedTransactionEntry entry;
  final NumberFormat amountFormat;
  final bool compact;

  TransactionEntity get transaction => entry.transaction;
  bool get isIncome => entry.kind == DisplayedTransactionKind.income;
  bool get isCard => transaction.assetType == AssetType.creditCard;
  bool get isTransfer => transaction.isInternalInvoicePayment;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    final isExpense = transaction.type == TransactionType.expense;
    final amountColor = isExpense ? design.expense : design.income;
    final iconFill = isExpense ? design.expenseFill : design.incomeFill;
    final description = transaction.description.trim();
    final category = transaction.categoryName?.trim() ?? '';
    final title = isTransfer
        ? 'Pagamento de fatura'
        : description.isEmpty
        ? category
        : description;
    final dateTime = DateFormat(
      'HH:mm',
      'pt_BR',
    ).format(transaction.transactionDate);
    final subtitle = compact
        ? '${formatTransactionDay(transaction.transactionDate)} • $dateTime'
        : _metadata(category == title ? '' : category, dateTime);
    final sign = entry.isInvoicePaymentTransfer
        ? ''
        : isIncome
        ? '+ '
        : '− ';
    final amount = '$sign${amountFormat.format(transaction.displayedAmount)}';
    final isPending = transaction.status == TransactionStatus.pending;
    final (status, statusFill, statusInk) = isPending
        ? ('Pendente', design.warningFill, design.onWarningFill)
        : isIncome
        ? ('Recebido', design.incomeFill, design.income)
        : ('Pago', design.expenseFill, design.expense);

    return Row(
      spacing: AppSpacing.md,
      children: [
        design.icon(_icon, iconFill, amountColor),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: compact ? AppSpacing.zero : AppSpacing.xs,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: design.title,
              ),
              Text(
                subtitle,
                maxLines: compact ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: design.body,
              ),
              if (!compact)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      _badge(design, status, statusFill, statusInk),
                      if (_seriesBadge case final label?)
                        _badge(design, label, design.neutral, design.muted),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                style: design.title.copyWith(color: amountColor),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _metadata(String category, String fallback) {
    final asset = transaction.assetName?.trim() ?? '';
    if (isTransfer) {
      final target = entry.pairedTransaction?.assetName?.trim() ?? '';
      if (asset.isNotEmpty && target.isNotEmpty) return '$asset → $target';
      if (asset.isNotEmpty) return asset;
      return 'Pagamento com saldo da conta';
    }

    final details = [
      if (category.isNotEmpty) category,
      if (asset.isNotEmpty) asset else if (isCard) 'Cartão',
    ];
    return details.isEmpty ? fallback : details.join(' • ');
  }

  String? get _seriesBadge {
    if (transaction.installmentNumber case final number?) {
      if (transaction.installmentCount case final count?) {
        return '$number/$count parcelas';
      }
    }

    if (transaction.recurrenceGroupId != null) return 'Recorrente';
    return null;
  }

  IconData get _icon {
    if (isTransfer) return AppIcons.swapHoriz;
    if (isCard) return AppIcons.creditCard;
    return switch (transaction.categoryIcon) {
      'car' => AppIcons.car,
      'food' => AppIcons.restaurant,
      'health' => AppIcons.healthAndSafety,
      'home' => AppIcons.home,
      'education' => AppIcons.school,
      'transporte' => AppIcons.bus,
      'salary' => AppIcons.work,
      'shopping' => AppIcons.shoppingBag,
      'default' => AppIcons.payments,
      'income' => AppIcons.arrowDown,
      'expense' => AppIcons.arrowUp,
      _ => isIncome ? AppIcons.arrowDown : AppIcons.arrowUp,
    };
  }

  Widget _badge(
    TransactionsDesign design,
    String label,
    Color fill,
    Color foreground,
  ) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: AppRadius.smAll,
    ),
    child: Text(label, style: design.text(11, 14, color: foreground)),
  );
}

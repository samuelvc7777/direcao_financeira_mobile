import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../../routes/app_pages.dart';
import 'transaction_form_theme.dart';

class TransactionTypeSelectorSheet extends StatelessWidget {
  const TransactionTypeSelectorSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = transactionFormTheme(context);
    final tokens = context.colors;
    return Theme(
      data: theme,
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.sheetTop,
          side: BorderSide(color: tokens.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderSubtle,
                    borderRadius: AppRadius.xsAll,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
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
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'O que deseja registrar?',
                            style: context.appTextTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      tooltip: 'Fechar',
                      style: IconButton.styleFrom(
                        backgroundColor: tokens.surfaceSubtle,
                        foregroundColor: tokens.textSecondary,
                      ),
                      icon: const AppIcon(
                        AppIcons.close,
                        size: AppIconSize.md,
                      ),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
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
                      const SizedBox(width: AppSpacing.md),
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
                const SizedBox(height: AppSpacing.md),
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
    final tokens = context.colors;
    final purchase = kind == TransactionFormKind.purchase;
    final badge = CircleAvatar(
      radius: 22,
      backgroundColor: kind.container(colors),
      foregroundColor: kind.accent(colors),
      child: AppIcon(
        kind.icon,
        size: AppIconSize.lg,
        color: kind.accent(colors),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          purchase ? 'Compra no cartão' : kind.title,
          style: context.appTextTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: transactionFormCaption.copyWith(color: tokens.textSecondary),
        ),
      ],
    );
    return Material(
      color: tokens.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: tokens.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: purchase
              ? Row(
                  children: [
                    badge,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: text),
                    const SizedBox(width: AppSpacing.md),
                    AppIcon(
                      AppIcons.chevronRight,
                      color: tokens.textSecondary,
                      size: AppIconSize.md,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [badge, const SizedBox(height: AppSpacing.md), text],
                ),
        ),
      ),
    );
  }
}

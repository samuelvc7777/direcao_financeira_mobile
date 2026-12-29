import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../routes/app_pages.dart';
import '../../widgets/filtered_data_loading_overlay.dart';
import '../../widgets/premium_access_guard.dart';
import 'transactions_controller.dart';
import 'widgets/transaction_type_selector_sheet.dart';
import 'widgets/transactions_day_group_section.dart';
import 'widgets/transactions_design.dart';
import 'widgets/transactions_empty_state.dart';
import 'widgets/transactions_filter_tabs.dart';
import 'widgets/transactions_header.dart';
import 'widgets/transactions_summary_cards.dart';

class TransactionsView extends GetView<TransactionsController> {
  const TransactionsView({super.key});

  static final _amountFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$ ',
  );
  static final _monthFormat = DateFormat('MMMM yyyy', 'pt_BR');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova transação',
        onPressed: () =>
            PremiumAccessGuard().run(() => _openCreateTransactionFlow(context)),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 0,
        child: AppIcon(
          AppIcons.add,
          color: colors.onPrimary,
          size: AppIconSize.xl,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.lg,
                      bottom: AppSpacing.md,
                    ),
                    child: Obx(() {
                      final loading =
                          controller.isLoading.value ||
                          controller.isMonthDataLoading.value;
                      return TransactionsHeader(
                        monthLabel: toBeginningOfSentenceCase(
                          _monthFormat.format(controller.selectedMonth.value),
                        ),
                        onPrevious: loading
                            ? null
                            : controller.goToPreviousMonth,
                        onNext: loading ? null : controller.goToNextMonth,
                      );
                    }),
                  ),
                  Expanded(
                    child: Obx(() {
                      final isLoading =
                          controller.isLoading.value ||
                          controller.isMonthDataLoading.value;
                      final selectedFilter = controller.selectedFilter.value;
                      final groups = isLoading
                          ? const <TransactionsDayGroup>[]
                          : controller.groupedVisibleTransactions;
                      final hasMonthTransactions =
                          !isLoading && controller.monthTransactions.isNotEmpty;
                      final income = isLoading
                          ? 0
                          : controller.totalIncomeCents;
                      final expense = isLoading
                          ? 0
                          : controller.totalExpenseCents;

                      return CustomScrollView(
                        key: ValueKey((
                          controller.selectedMonth.value,
                          selectedFilter,
                        )),
                        semanticChildCount: groups.length,
                        slivers: [
                          SliverToBoxAdapter(
                            child: TransactionsSummaryCards(
                              incomeAmount: _amountFormat.format(income / 100),
                              expenseAmount: _amountFormat.format(
                                expense / 100,
                              ),
                              hasIncome: income != 0,
                              hasExpense: expense != 0,
                              isLoading: isLoading,
                            ),
                          ),
                          if (hasMonthTransactions || isLoading)
                            SliverPadding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.lg,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: TransactionsFilterTabs(
                                  selectedFilter: selectedFilter,
                                  onFilterChanged: controller.changeFilter,
                                  isLoading: isLoading,
                                ),
                              ),
                            ),
                          if (groups.isEmpty)
                            SliverPadding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.lg,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: isLoading
                                    ? const _TransactionsListSkeleton()
                                    : TransactionsEmptyState(
                                        isFiltered: hasMonthTransactions,
                                      ),
                              ),
                            )
                          else
                            SliverList.builder(
                              itemCount: groups.length,
                              itemBuilder: (context, index) => Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.lg,
                                ),
                                child: TransactionsDayGroupSection(
                                  group: groups[index],
                                  amountFormat: _amountFormat,
                                  onTransactionTap: (entry) => unawaited(
                                    _showTransactionActions(context, entry),
                                  ),
                                ),
                              ),
                            ),
                          const SliverToBoxAdapter(child: SizedBox(height: 88)),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateTransactionFlow(BuildContext context) async {
    if (!context.mounted) return;
    final colors = context.colors;
    await Get.bottomSheet<void>(
      Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 448),
          child: const TransactionTypeSelectorSheet(),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: colors.transparent,
      barrierColor: colors.scrim,
    );
  }

  Future<void> _onEditTransaction(TransactionEntity transaction) async {
    if (transaction.assetType == AssetType.creditCard) {
      Get.toNamed(AppRoutes.transactionCreditCard, arguments: transaction);
    } else {
      Get.toNamed(AppRoutes.transactionExpense, arguments: transaction);
    }
  }

  Future<void> _showTransactionActions(
    BuildContext context,
    DisplayedTransactionEntry entry,
  ) async {
    final design = TransactionsDesign(context);
    final action = await showModalBottomSheet<_TransactionAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: design.tokens.transparent,
      barrierColor: design.backdrop,
      constraints: const BoxConstraints(maxWidth: 448),
      builder: (_) =>
          _TransactionActionsSheet(entry: entry, amountFormat: _amountFormat),
    );
    if (!context.mounted) return;

    final transaction = entry.transaction;
    switch (action) {
      case _TransactionAction.edit:
        await PremiumAccessGuard().run(() => _onEditTransaction(transaction));
      case _TransactionAction.delete:
        await _confirmDelete(context, transaction);
      case null:
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TransactionEntity transaction,
  ) async {
    final isInstallment = transaction.installmentGroupId != null;
    final isRecurring = transaction.recurrenceGroupId != null;
    final isGrouped = isInstallment || isRecurring;
    final design = TransactionsDesign(context);
    Get.closeAllSnackbars();

    final scope = await showDialog<TransactionMutationScope>(
      context: context,
      barrierColor: design.backdrop,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: design.surface,
        surfaceTintColor: design.tokens.transparent,
        constraints: const BoxConstraints(maxWidth: 358),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: design.outline),
        ),
        title: Text('Excluir transação?', style: design.heading),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isInstallment
                  ? 'Esta compra é parcelada. Deseja excluir apenas esta parcela ou todas as parcelas?'
                  : isRecurring
                  ? 'Este lançamento é recorrente. Deseja excluir apenas esta ocorrência ou todas as ocorrências?'
                  : 'Esta ação removerá o lançamento selecionado do seu histórico.',
              style: design.text(
                14,
                20,
                weight: FontWeight.w400,
                color: design.muted,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _TransactionButton(
              label: isGrouped ? 'Apenas esta' : 'Excluir transação',
              background: design.error,
              foreground: design.onError,
              onPressed: () =>
                  Navigator.pop(context, TransactionMutationScope.current),
            ),
            if (isGrouped) ...[
              const SizedBox(height: AppSpacing.sm),
              _TransactionButton(
                label: isInstallment
                    ? 'Todas as parcelas'
                    : 'Todas as ocorrências',
                background: design.errorFill,
                foreground: design.onErrorFill,
                onPressed: () =>
                    Navigator.pop(context, TransactionMutationScope.all),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            _TransactionButton(
              label: 'Cancelar',
              background: design.low,
              foreground: design.ink,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted ||
        scope == null ||
        controller.isDeletingTransaction(transaction.id)) {
      return;
    }
    Get.closeAllSnackbars();
    await controller.deleteTransaction(transaction.id, scope: scope);
  }
}

class _TransactionsListSkeleton extends StatelessWidget {
  const _TransactionsListSkeleton();

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Semantics(
      label: 'Carregando transações',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FilteredDataLoadingLine(width: 128, height: 14),
          const SizedBox(height: AppSpacing.sm),
          DecoratedBox(
            decoration: design.panel(color: design.surface),
            child: Column(
              children: [
                for (final (index, width) in [96.0, 72.0, 112.0].indexed) ...[
                  if (index > 0)
                    Divider(height: 1, thickness: 1, color: design.outline),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.lg,
                    ),
                    child: Row(
                      spacing: AppSpacing.md,
                      children: [
                        const FilteredDataLoadingLine(width: 40, height: 40),
                        Expanded(
                          child: Column(
                            spacing: AppSpacing.sm,
                            children: [
                              FilteredDataLoadingLine(width: width, height: 14),
                              const FilteredDataLoadingLine(
                                width: 60,
                                height: 12,
                              ),
                            ],
                          ),
                        ),
                        const FilteredDataLoadingLine(width: 64, height: 14),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _TransactionAction { edit, delete }

class _TransactionActionsSheet extends StatelessWidget {
  const _TransactionActionsSheet({
    required this.entry,
    required this.amountFormat,
  });

  final DisplayedTransactionEntry entry;
  final NumberFormat amountFormat;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    return Material(
      color: design.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.sheetTop,
        side: BorderSide(color: design.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: design.outline,
                    borderRadius: AppRadius.xsAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: design.panel(color: design.low),
                child: TransactionDisplayContent(
                  entry: entry,
                  amountFormat: amountFormat,
                  compact: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (entry.canEditOrDelete &&
                  !entry.transaction.isInternalInvoicePayment) ...[
                _TransactionButton(
                  label: 'Editar transação',
                  icon: AppIcons.edit,
                  background: design.surface,
                  foreground: design.ink,
                  border: design.outline,
                  onPressed: () =>
                      Navigator.pop(context, _TransactionAction.edit),
                ),
                const SizedBox(height: AppSpacing.sm),
                _TransactionButton(
                  label: 'Excluir transação',
                  icon: AppIcons.delete,
                  background: design.surface,
                  foreground: design.error,
                  border: design.outline,
                  onPressed: () =>
                      Navigator.pop(context, _TransactionAction.delete),
                ),
              ] else
                Text(
                  'Pagamento de fatura gerado pelo sistema.',
                  style: design.body,
                ),
              const SizedBox(height: AppSpacing.md),
              _TransactionButton(
                label: 'Cancelar',
                background: design.low,
                foreground: design.ink,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionButton extends StatelessWidget {
  const _TransactionButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.icon,
    this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final design = TransactionsDesign(context);
    final leading = icon;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: background,
        textStyle: design.title,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.all(AppSpacing.md),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        side: border == null ? null : BorderSide(color: border!),
      ),
      child: leading == null
          ? Text(label, textAlign: TextAlign.center)
          : Row(
              spacing: AppSpacing.md,
              children: [
                AppIcon(leading, size: AppIconSize.md, color: foreground),
                Expanded(child: Text(label)),
              ],
            ),
    );
  }
}

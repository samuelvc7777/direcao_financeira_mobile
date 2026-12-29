import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/bank_account_entity.dart';
import '../../../../domain/entities/category_entity.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../transactions_controller.dart';
import '../widgets/transaction_form_fields.dart';
import '../widgets/transaction_form_theme.dart';
import '../widgets/transaction_selection_field.dart';

class TransactionFormView extends StatefulWidget {
  const TransactionFormView({super.key});

  @override
  State<TransactionFormView> createState() => _TransactionFormViewState();
}

class _TransactionFormViewState extends State<TransactionFormView> {
  TransactionsController get controller => Get.find<TransactionsController>();
  @override
  void initState() {
    super.initState();
    final argument = Get.arguments;
    editingTransaction = argument is TransactionEntity ? argument : null;
    if (editingTransaction != null) {
      final trans = editingTransaction!;
      selectedType.value = trans.type;
      amountController.text = transactionCurrency(trans.amountCents / 100);
      descriptionController.text = trans.description;
      isPaid.value = trans.status == TransactionStatus.cleared;
      selectedDate.value = trans.transactionDate;
      isRecurring.value = trans.recurrenceGroupId != null;
      recurrenceCount.value = trans.recurrenceCount ?? 2;
      selectedAccount.value = controller.activeAccounts.firstWhereOrNull(
        (a) => a.id == trans.bankAccountId,
      );
      selectedCategory.value = controller.categories.firstWhereOrNull(
        (c) => c.id == trans.categoryId,
      );
    } else if (argument is TransactionType) {
      selectedType.value = argument;
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  late final TransactionEntity? editingTransaction;
  final Rx<TransactionType> selectedType = TransactionType.expense.obs;
  final RxBool isPaid = true.obs;
  final RxBool isRecurring = false.obs;
  final RxInt recurrenceCount = 2.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<BankAccountEntity?> selectedAccount = Rx<BankAccountEntity?>(null);
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);

  void _toggleType(TransactionType type) {
    if (editingTransaction != null || selectedType.value == type) return;
    selectedType.value = type;
    selectedCategory.value = null;
    isPaid.value = true;
    isRecurring.value = false;
    recurrenceCount.value = 2;
  }

  @override
  Widget build(BuildContext context) {
    final theme = transactionFormTheme(context);
    final colors = theme.colorScheme;
    final tokens = context.colors;
    final editing = editingTransaction != null;
    return Theme(
      data: theme,
      child: Obx(() {
        final expense = selectedType.value == TransactionType.expense;
        final kind = expense
            ? TransactionFormKind.expense
            : TransactionFormKind.income;
        final accent = kind.accent(colors);
        final tint = kind.container(colors).withValues(alpha: .6);
        if (controller.isLoading.value) {
          return Scaffold(
            body: AppLoadingScreen(
              label: editing ? 'Carregando transação' : 'Preparando formulário',
              accentColor: accent,
            ),
          );
        }
        return TransactionFormLayout(
          kind: kind,
          title: editing ? 'Editar transação' : kind.title,
          typeSelector: editing ? null : _typeSelector(colors, tokens, expense),
          formKey: _formKey,
          isSaving: controller.isSubmitting.value,
          saveLabel: editing ? 'Salvar alterações' : 'Salvar transação',
          savingLabel: 'Salvando transação...',
          onSave: _handleSave,
          fields: [
            TransactionAmountField(
              label: expense ? 'Valor da saída' : 'Valor da entrada',
              controller: amountController,
              accent: accent,
            ),
            TransactionFieldLabel(
              label: 'Status',
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: TransactionChoiceButton(
                      label: expense ? 'Pago' : 'Recebido',
                      icon: AppIcons.checkCircle,
                      selected: isPaid.value,
                      accent: accent,
                      containerColor: tint,
                      onPressed: () => isPaid.value = true,
                    ),
                  ),
                  Expanded(
                    child: TransactionChoiceButton(
                      label: 'Pendente',
                      icon: AppIcons.schedule,
                      selected: !isPaid.value,
                      accent: accent,
                      containerColor: tint,
                      onPressed: () => isPaid.value = false,
                    ),
                  ),
                ],
              ),
            ),
            if (!editing) _recurrence(colors, tokens, accent),
            TransactionDateField(
              value: selectedDate.value,
              onChanged: (date) => selectedDate.value = date,
              accent: tokens.primary,
              containerColor: tokens.surfaceSelected,
            ),
            TransactionSelectionField<BankAccountEntity>(
              label: 'Conta',
              hint: 'Selecione a conta',
              error: 'Selecione a conta.',
              items: controller.activeAccounts,
              value: selectedAccount.value,
              onChanged: (account) => selectedAccount.value = account,
              itemLabel: (account) =>
                  '${account.name} — ${transactionCurrency(account.currentBalance)}',
              icon: AppIcons.bank,
              accent: tokens.accentInfo,
            ),
            TransactionSelectionField<CategoryEntity>(
              key: ValueKey(kind),
              label: 'Categoria',
              hint: 'Selecione a categoria',
              error: 'Selecione uma categoria.',
              items: expense
                  ? controller.expenseCategories
                  : controller.incomeCategories,
              value: selectedCategory.value,
              onChanged: (category) => selectedCategory.value = category,
              itemLabel: (category) => category.name,
              itemIcon: transactionCategoryIcon,
              icon: AppIcons.category,
              accent: accent,
            ),
            TransactionDescriptionField(
              controller: descriptionController,
              hint: expense
                  ? 'Ex.: Abastecimento no posto'
                  : 'Ex.: Repasse de corridas da semana',
            ),
          ],
        );
      }),
    );
  }

  Widget _typeSelector(
    ColorScheme colors,
    AppColorTokens tokens,
    bool expense,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          Expanded(
            child: TransactionChoiceButton(
              label: 'Saída',
              selected: expense,
              accent: tokens.negative,
              containerColor: tokens.surface,
              segment: true,
              height: 36,
              onPressed: () => _toggleType(TransactionType.expense),
            ),
          ),
          Expanded(
            child: TransactionChoiceButton(
              label: 'Entrada',
              selected: !expense,
              accent: TransactionFormKind.income.accent(colors),
              containerColor: tokens.surface,
              segment: true,
              height: 36,
              onPressed: () => _toggleType(TransactionType.income),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recurrence(
    ColorScheme colors,
    AppColorTokens tokens,
    Color accent,
  ) => TransactionFormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recorrência mensal',
                    style: context.appTextTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    'Repetir automaticamente todo mês',
                    style: transactionFormCaption.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              label: 'Recorrência mensal',
              child: Switch(
                value: isRecurring.value,
                activeTrackColor: accent,
                onChanged: (value) {
                  isRecurring.value = value;
                  recurrenceCount.value = 2;
                },
              ),
            ),
          ],
        ),
        if (isRecurring.value) ...[
          Divider(color: tokens.borderSubtle),
          TransactionFieldLabel(
            label: 'Meses de recorrência',
            child: DropdownButtonFormField<int>(
              initialValue: recurrenceCount.value,
              isExpanded: true,
              menuMaxHeight: 280,
              decoration: transactionFieldDecoration(colors),
              items: [
                for (var count = 2; count <= 60; count++)
                  DropdownMenuItem(value: count, child: Text('$count meses')),
              ],
              onChanged: (value) {
                if (value != null) recurrenceCount.value = value;
              },
            ),
          ),
        ],
      ],
    ),
  );

  Future<void> _handleSave() async {
    if (controller.isSubmitting.value ||
        _formKey.currentState?.validate() != true) {
      return;
    }
    if (editingTransaction != null) {
      final amountCents = transactionAmountCents(amountController.text);
      if (editingTransaction!.recurrenceGroupId != null) {
        _showScopeDialog(amountCents);
      } else {
        await controller.updateTransaction(
          editingTransaction!.id,
          status: isPaid.value
              ? TransactionStatus.cleared
              : TransactionStatus.pending,
          categoryId: selectedCategory.value!.id,
          description: descriptionController.text.trim().isEmpty
              ? selectedCategory.value!.name
              : descriptionController.text.trim(),
          amountCents: amountCents,
          transactionDate: selectedDate.value,
          scope: TransactionMutationScope.current,
        );
      }
    } else {
      final amountCents = transactionAmountCents(amountController.text);
      final resolvedStatus = isPaid.value
          ? TransactionStatus.cleared
          : TransactionStatus.pending;
      await controller.createTransaction(
        type: selectedType.value,
        status: resolvedStatus,
        assetType: AssetType.bankAccount,
        amountCents: amountCents,
        categoryId: selectedCategory.value!.id,
        description: descriptionController.text.trim().isEmpty
            ? selectedCategory.value!.name
            : descriptionController.text.trim(),
        transactionDate: selectedDate.value,
        bankAccountId: selectedAccount.value!.id,
        creditCardId: null,
        recurrenceCount: isRecurring.value ? recurrenceCount.value : null,
      );
    }
  }

  void _showScopeDialog(int amountCents) {
    final tokens = context.colors;
    final textTheme = context.appTextTheme;
    Get.dialog(
      AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: tokens.borderSubtle),
        ),
        title: Text(
          'Editar recorrência',
          style: textTheme.headlineSmall?.copyWith(color: tokens.textPrimary),
        ),
        content: Text(
          'Deseja aplicar as mudanças apenas nesta ocorrência ou em todas?',
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancelar',
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _performUpdate(amountCents, TransactionMutationScope.all);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.negativeSoft,
              foregroundColor: tokens.onNegativeSoft,
              elevation: 0,
            ),
            child: const Text('Todas'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _performUpdate(amountCents, TransactionMutationScope.current);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.purple,
              foregroundColor: tokens.contrastOn(tokens.purple),
              elevation: 0,
            ),
            child: const Text('Apenas esta'),
          ),
        ],
      ),
    );
  }

  void _performUpdate(int amountCents, TransactionMutationScope scope) {
    controller.updateTransaction(
      editingTransaction!.id,
      status: isPaid.value
          ? TransactionStatus.cleared
          : TransactionStatus.pending,
      categoryId: selectedCategory.value!.id,
      description: descriptionController.text.trim().isEmpty
          ? selectedCategory.value!.name
          : descriptionController.text.trim(),
      amountCents: amountCents,
      transactionDate: selectedDate.value,
      scope: scope,
    );
  }
}

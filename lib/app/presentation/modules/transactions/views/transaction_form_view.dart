import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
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
          typeSelector: editing ? null : _typeSelector(colors, expense),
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
                spacing: 8,
                children: [
                  Expanded(
                    child: TransactionChoiceButton(
                      label: expense ? 'Pago' : 'Recebido',
                      icon: Icons.check_circle_outline,
                      selected: isPaid.value,
                      accent: accent,
                      containerColor: tint,
                      onPressed: () => isPaid.value = true,
                    ),
                  ),
                  Expanded(
                    child: TransactionChoiceButton(
                      label: 'Pendente',
                      icon: Icons.schedule,
                      selected: !isPaid.value,
                      accent: accent,
                      containerColor: tint,
                      onPressed: () => isPaid.value = false,
                    ),
                  ),
                ],
              ),
            ),
            if (!editing) _recurrence(colors, accent),
            TransactionDateField(
              value: selectedDate.value,
              onChanged: (date) => selectedDate.value = date,
              accent: colors.primary,
              containerColor: colors.primaryContainer.withValues(alpha: .5),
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
              icon: Icons.account_balance_outlined,
              accent: colors.secondary,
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
              icon: Icons.category_outlined,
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

  Widget _typeSelector(ColorScheme colors, bool expense) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: TransactionChoiceButton(
              label: 'Saída',
              selected: expense,
              accent: colors.error,
              containerColor: colors.formSheetSurface,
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
              containerColor: colors.formSheetSurface,
              segment: true,
              height: 36,
              onPressed: () => _toggleType(TransactionType.income),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recurrence(ColorScheme colors, Color accent) => TransactionFormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recorrência mensal',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Repetir automaticamente todo mês',
                    style: transactionFormCaption.copyWith(
                      color: colors.onSurfaceVariant,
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
          Divider(color: colors.outlineVariant),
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
    final cs = Get.theme.colorScheme;
    Get.dialog(
      AlertDialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Editar recorrência',
          style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Deseja aplicar as mudanças apenas nesta ocorrência ou em todas?',
          style: TextStyle(color: cs.onSurface.withValues(alpha: 0.72)),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancelar',
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.62)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _performUpdate(amountCents, TransactionMutationScope.all);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: cs.errorContainer,
              foregroundColor: cs.onErrorContainer,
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
              backgroundColor: AppColors.violet,
              foregroundColor: cs.onPrimary,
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

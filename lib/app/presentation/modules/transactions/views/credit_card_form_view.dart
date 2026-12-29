import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/category_entity.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../transactions_controller.dart';
import '../widgets/transaction_form_fields.dart';
import '../widgets/transaction_form_theme.dart';
import '../widgets/transaction_selection_field.dart';

class CreditCardFormView extends StatefulWidget {
  const CreditCardFormView({super.key});

  @override
  State<CreditCardFormView> createState() => _CreditCardFormViewState();
}

class _CreditCardFormViewState extends State<CreditCardFormView> {
  TransactionsController get controller => Get.find<TransactionsController>();
  @override
  void initState() {
    super.initState();
    final argument = Get.arguments;
    editingTransaction = argument is TransactionEntity ? argument : null;
    if (editingTransaction != null) {
      final trans = editingTransaction!;
      amountController.text = transactionCurrency(trans.amountCents / 100);
      descriptionController.text = trans.description;
      selectedDate.value = trans.transactionDate;
      installmentCount.value = trans.installmentCount ?? 1;
      selectedCard.value = controller.activeCards.firstWhereOrNull(
        (c) => c.id == trans.creditCardId,
      );
      selectedCategory.value = controller.categories.firstWhereOrNull(
        (c) => c.id == trans.categoryId,
      );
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
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxInt installmentCount = 1.obs;
  final Rx<CreditCardEntity?> selectedCard = Rx<CreditCardEntity?>(null);
  final Rx<CategoryEntity?> selectedCategory = Rx<CategoryEntity?>(null);

  void _incrementInstallments() {
    if (editingTransaction == null && installmentCount.value < 48) {
      installmentCount.value++;
    }
  }

  void _decrementInstallments() {
    if (editingTransaction == null && installmentCount.value > 1) {
      installmentCount.value--;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = transactionFormTheme(context);
    final colors = theme.colorScheme;
    const kind = TransactionFormKind.purchase;
    final accent = kind.accent(colors);
    final tint = kind.container(colors);
    final editing = editingTransaction != null;
    return Theme(
      data: theme,
      child: Obx(() {
        if (controller.isLoading.value) {
          return Scaffold(
            body: AppLoadingScreen(
              label: editing ? 'Carregando compra' : 'Preparando formulário',
              accentColor: accent,
            ),
          );
        }
        return TransactionFormLayout(
          kind: kind,
          title: editing ? 'Editar compra' : kind.title,
          subtitle: 'Lançamento no cartão de crédito',
          formKey: _formKey,
          isSaving: controller.isSubmitting.value,
          saveLabel: editing ? 'Salvar alterações' : 'Salvar compra',
          savingLabel: 'Salvando compra...',
          onSave: _handleSave,
          fields: [
            TransactionAmountField(
              label: editing ? 'Valor da transação' : 'Valor total da compra',
              controller: amountController,
              accent: accent,
            ),
            _installments(colors, accent, tint, editing),
            TransactionDateField(
              value: selectedDate.value,
              onChanged: (date) => selectedDate.value = date,
              accent: accent,
              containerColor: tint.withValues(alpha: .6),
            ),
            TransactionSelectionField<CreditCardEntity>(
              label: 'Cartão',
              hint: 'Selecione um cartão',
              error: 'Selecione um cartão.',
              items: controller.activeCards,
              value: selectedCard.value,
              onChanged: (card) => selectedCard.value = card,
              itemLabel: (card) => card.name,
              itemSubtitle: _cardDetails,
              icon: AppIcons.creditCard,
              accent: accent,
              badgeColor: tint,
            ),
            TransactionSelectionField<CategoryEntity>(
              label: 'Categoria',
              hint: 'Selecione uma categoria',
              error: 'Selecione uma categoria.',
              items: controller.expenseCategories,
              value: selectedCategory.value,
              onChanged: (category) => selectedCategory.value = category,
              itemLabel: (category) => category.name,
              itemIcon: transactionCategoryIcon,
              icon: AppIcons.category,
              accent: accent,
              badgeColor: tint,
              grid: true,
            ),
            TransactionDescriptionField(
              controller: descriptionController,
              hint: 'Ex.: Troca de óleo e filtros',
              accent: accent,
            ),
          ],
        );
      }),
    );
  }

  String _cardDetails(CreditCardEntity card) => [
    if (card.brand.isNotEmpty) card.brand,
    if (card.lastFourDigits.isNotEmpty) '•••• ${card.lastFourDigits}',
    'Disp. ${transactionCurrency(card.availableLimit)}',
  ].join(' • ');

  Widget _installments(
    ColorScheme colors,
    Color accent,
    Color tint,
    bool editing,
  ) {
    final count = installmentCount.value;
    final tokens = context.colors;
    return TransactionFormCard(
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Parcelamento', style: transactionFormLabel),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: amountController,
                  builder: (context, value, _) {
                    final cents = transactionAmountCents(value.text);
                    final amount = transactionCurrency(
                      cents / (100 * (editing ? 1 : count)),
                    );
                    final summary = count == 1
                        ? 'À vista (1x de $amount)'
                        : editing
                        ? '${editingTransaction!.installmentNumber ?? 1}/$count • $amount'
                        : '${count}x de $amount';
                    return Text(
                      summary,
                      style: transactionFormCaption.copyWith(
                        color: tokens.textSecondary,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (!editing)
            IconButton.outlined(
              tooltip: 'Diminuir parcelas',
              style: IconButton.styleFrom(
                foregroundColor: tokens.textPrimary,
                backgroundColor: tokens.surface,
                side: BorderSide(color: tokens.borderSubtle),
              ),
              onPressed: count > 1 ? _decrementInstallments : null,
              icon: const AppIcon(AppIcons.remove, size: 18),
            ),
          Text(
            '${count}x',
            style: context.appTextTheme.titleMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!editing)
            IconButton.filled(
              tooltip: 'Aumentar parcelas',
              style: IconButton.styleFrom(
                backgroundColor: tint,
                foregroundColor: accent,
              ),
              onPressed: count < 48 ? _incrementInstallments : null,
              icon: AppIcon(AppIcons.add, size: 18, color: accent),
            ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    if (controller.isSubmitting.value ||
        _formKey.currentState?.validate() != true) {
      return;
    }
    final amountCents = transactionAmountCents(amountController.text);
    if (editingTransaction != null) {
      if (editingTransaction!.installmentGroupId != null) {
        _showScopeDialog(amountCents);
      } else {
        await controller.updateTransaction(
          editingTransaction!.id,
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
      await controller.createTransaction(
        type: TransactionType.expense,
        assetType: AssetType.creditCard,
        amountCents: amountCents,
        categoryId: selectedCategory.value!.id,
        description: descriptionController.text.trim().isEmpty
            ? selectedCategory.value!.name
            : descriptionController.text.trim(),
        transactionDate: selectedDate.value,
        creditCardId: selectedCard.value!.id,
        installmentCount: installmentCount.value,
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
          'Editar Parcelamento',
          style: textTheme.headlineSmall?.copyWith(color: tokens.textPrimary),
        ),
        content: Text(
          'Deseja aplicar as mudanças apenas nesta parcela ou em todas?',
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

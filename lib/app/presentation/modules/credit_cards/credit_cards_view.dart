import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/entities/credit_card_entity.dart';
import '../../widgets/finance_management_design.dart';
import '../home/widgets/invoice_payment_sheet.dart';
import 'credit_cards_controller.dart';
import 'widgets/credit_card_form_sheet.dart';
import 'widgets/credit_cards_content.dart';

class CreditCardsView extends GetView<CreditCardsController> {
  const CreditCardsView({super.key});

  @override
  Widget build(BuildContext context) {
    const section = FinanceSection.cards;
    return FinancePage(
      section: section,
      child: Obx(() {
        if (controller.isLoading.value) {
          return const FinanceLoading(section: section);
        }
        if (controller.errorMessage.value case final message?) {
          return FinanceLoadError(message, controller.loadCreditCards);
        }

        final active = controller.activeCards;
        final inactive = controller.inactiveCards;
        if (active.isEmpty && inactive.isEmpty) {
          return FinanceEmpty(
            section: section,
            title: 'Nenhum cartão cadastrado',
            message:
                'Cadastre seu primeiro cartão de crédito para acompanhar limites, datas de fechamento e faturas.',
            onAdd: () => _openForm(context),
          );
        }
        return CreditCardsContent(
          activeCards: active,
          inactiveCards: inactive,
          onAdd: () => _openForm(context),
          onEdit: (card) => _openForm(context, card),
          onPay: (card) {
            showInvoicePaymentSheet(
              context: context,
              card: card,
              accounts: controller.bankAccounts,
              onSubmit: (result) => controller.submitInvoicePayment(
                card: card,
                bankAccount: result.bankAccount,
                mode: result.mode,
                amountCents: result.amountCents,
              ),
            );
          },
          isPaying: (card) => controller.isProcessingInvoicePayment(card.id),
        );
      }),
    );
  }

  void _openForm(BuildContext context, [CreditCardEntity? card]) {
    final cardsController = controller;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            CreditCardFormSheet(card: card, controller: cardsController),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/credit_card_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';
import 'invoice_payment_sheet.dart';

class CreditCardsSection extends StatefulWidget {
  const CreditCardsSection({super.key, required this.controller});

  final HomeController controller;

  @override
  State<CreditCardsSection> createState() => _CreditCardsSectionState();
}

class _CreditCardsSectionState extends State<CreditCardsSection> {
  bool _open = true;
  final _date = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final controller = widget.controller;
    return Obx(() {
      final visible = controller.isBalanceVisible.value;
      final cards = controller.cartoes
          .where((card) => _open ? card.hasOpenInvoice : card.hasClosedInvoice)
          .toList();
      final total = cards.fold<double>(0, (sum, card) => sum + _amount(card));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HomeSectionHeading(
            'Cartões de crédito',
            dot: HomeDesign.violet,
            onPressed: () =>
                PremiumAccessGuard().run(() => Get.toNamed('/credit-cards')),
          ),
          homeSegments(
            design,
            const ['Faturas abertas', 'Faturas fechadas'],
            _open ? 0 : 1,
            (index) => setState(() => _open = index == 0),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (cards.isEmpty)
                homeEmpty(
                  design,
                  _open
                      ? 'Nenhuma fatura aberta no momento'
                      : 'Nenhuma fatura fechada encontrada',
                  _open
                      ? Icons.credit_card_off_outlined
                      : Icons.receipt_long_outlined,
                  design.low,
                  HomeDesign.violet,
                )
              else
                SingleChildScrollView(
                  key: ValueKey(_open),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      for (final card in cards)
                        _invoice(context, design, card, visible),
                    ],
                  ),
                ),
              homeTotal(
                design,
                _open
                    ? 'Total em faturas abertas'
                    : 'Total em faturas fechadas',
                design.money(total, visible),
              ),
            ],
          ),
        ],
      );
    });
  }

  double _amount(CreditCardEntity card) =>
      _open ? card.openInvoice : card.closedInvoice;

  Widget _invoice(
    BuildContext context,
    HomeDesign design,
    CreditCardEntity card,
    bool visible,
  ) {
    final controller = widget.controller;
    final date = _open ? card.openInvoiceClosingDate : card.nextDueDate;
    final overdue = card.isInvoiceOverdue;
    final paying = controller.isProcessingInvoicePayment(card.id);
    final dateText = date == null
        ? (_open ? 'Fatura em aberto' : 'Fatura fechada')
        : '${_open
              ? 'Fecha em'
              : overdue
              ? 'Venceu em'
              : 'Vencimento:'} ${_date.format(date)}';
    return Container(
      width: 256,
      decoration: design.panel(),
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 4,
            children: [
              if (_open)
                Icon(Icons.credit_card, size: 18, color: HomeDesign.violet),
              Expanded(
                child: Text(
                  card.name,
                  style: design.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_open && (overdue || card.isInvoiceDueToday))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: design.panel(
                    radius: 99,
                    color: overdue ? design.error : design.goal,
                    outlined: false,
                  ),
                  child: Row(
                    spacing: 4,
                    children: [
                      Icon(
                        overdue ? Icons.error_outline : Icons.schedule,
                        size: 14,
                        color: overdue ? design.onError : design.onGoal,
                      ),
                      Text(
                        overdue ? 'Fatura em atraso' : 'Vence hoje',
                        style: design.badge.copyWith(
                          color: overdue ? design.onError : design.onGoal,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                design.money(_amount(card), visible),
                style: design.headline,
              ),
              Text(
                'Limite disponível: ${design.money(card.availableLimit, visible)}',
                style: design.body,
              ),
              if (!_open) Text(dateText, style: design.body),
            ],
          ),
          if (_open)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: design.outline)),
              ),
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                spacing: 4,
                children: [
                  Icon(Icons.event, size: 16, color: design.muted),
                  Expanded(child: Text(dateText, style: design.body)),
                ],
              ),
            )
          else if (card.canPayInvoice)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: design.purple,
                foregroundColor: design.onPurple,
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: paying
                  ? null
                  : () => PremiumAccessGuard().run(
                      () => showInvoicePaymentSheet(
                        context: context,
                        card: card,
                        accounts: controller.contas,
                        onSubmit: (result) => controller.submitInvoicePayment(
                          card: card,
                          bankAccount: result.bankAccount,
                          mode: result.mode,
                          amountCents: result.amountCents,
                        ),
                      ),
                    ),
              child: Text(
                paying ? 'Pagando...' : 'Pagar fatura',
                style: design.label.copyWith(color: design.onPurple),
              ),
            ),
        ],
      ),
    );
  }
}

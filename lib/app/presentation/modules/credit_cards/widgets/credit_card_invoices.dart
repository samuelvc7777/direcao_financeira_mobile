import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../widgets/finance_management_design.dart';
import '../../home/widgets/home_design.dart';

class CreditCardInvoices extends StatefulWidget {
  const CreditCardInvoices({
    super.key,
    required this.cards,
    required this.onPay,
    required this.isPaying,
  });

  final List<CreditCardEntity> cards;
  final ValueChanged<CreditCardEntity> onPay;
  final bool Function(CreditCardEntity) isPaying;

  @override
  State<CreditCardInvoices> createState() => _CreditCardInvoicesState();
}

class _CreditCardInvoicesState extends State<CreditCardInvoices>
    with AutomaticKeepAliveClientMixin {
  var _open = true;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final design = HomeDesign(context);
    final invoices = widget.cards.where(
      (card) => _open ? card.hasOpenInvoice : card.hasClosedInvoice,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const FinanceSectionTitle(
          section: FinanceSection.cards,
          title: 'Faturas',
        ),
        homeSegments(
          design,
          const ['Faturas abertas', 'Faturas fechadas'],
          _open ? 0 : 1,
          (index) => setState(() => _open = index == 0),
        ),
        if (invoices.isEmpty)
          homeEmpty(
            design,
            _open
                ? 'Nenhuma fatura aberta no momento'
                : 'Nenhuma fatura fechada encontrada',
            AppIcons.receipt,
            design.purple,
            design.onPurple,
          ),
        for (final card in invoices)
          _InvoiceCard(
            card: card,
            open: _open,
            paymentAction: _open || !card.canPayInvoice
                ? null
                : Obx(() {
                    final paying = widget.isPaying(card);
                    return FilledButton(
                      onPressed: paying ? null : () => widget.onPay(card),
                      style: FilledButton.styleFrom(
                        backgroundColor: design.purple,
                        foregroundColor: design.onPurple,
                        minimumSize: const Size(0, 40),
                        textStyle: design.label,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.mdAll,
                        ),
                      ),
                      child: Text(paying ? 'Pagando...' : 'Pagar fatura'),
                    );
                  }),
          ),
      ],
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({
    required this.card,
    required this.open,
    this.paymentAction,
  });

  final CreditCardEntity card;
  final bool open;
  final Widget? paymentAction;
  static final _date = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final overdue = card.isInvoiceOverdue;
    final date = open ? card.openInvoiceClosingDate : card.nextDueDate;
    final dateLabel = open
        ? 'Fecha em'
        : (overdue ? 'Venceu em' : 'Vencimento:');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: design.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              if (open)
                AppIcon(
                  AppIcons.creditCard,
                  size: 18,
                  color: context.colors.purple,
                ),
              Expanded(
                child: Text(
                  card.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: design.title,
                ),
              ),
              if (open)
                Text('•••• ${card.lastFourDigits}', style: design.body)
              else if (overdue || card.isInvoiceDueToday)
                _InvoiceStatus(overdue: overdue),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  design.money(
                    open ? card.openInvoice : card.closedInvoice,
                    true,
                  ),
                  style: design.headline,
                ),
              ),
              if (date != null)
                Flexible(
                  child: Text(
                    '$dateLabel ${_date.format(date)}',
                    textAlign: TextAlign.end,
                    style: design.body,
                  ),
                ),
            ],
          ),
          ?paymentAction,
        ],
      ),
    );
  }
}

class _InvoiceStatus extends StatelessWidget {
  const _InvoiceStatus({required this.overdue});
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final color = overdue ? design.onError : design.onGoal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: design.panel(
        radius: 99,
        color: overdue ? design.error : design.goal,
        outlined: false,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          AppIcon(
            overdue ? AppIcons.error : AppIcons.schedule,
            size: 12,
            color: color,
          ),
          Text(
            overdue ? 'Em atraso' : 'Vence hoje',
            style: design.badge.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

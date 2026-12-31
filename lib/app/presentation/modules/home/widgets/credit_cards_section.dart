import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';
import 'finance_tour.dart';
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
    final colors = context.colors;
    final controller = widget.controller;
    return Obx(() {
      final visible = controller.isBalanceVisible.value;
      final cards = controller.cartoes
          .where((card) => _open ? card.hasOpenInvoice : card.hasClosedInvoice)
          .toList();
      final total = cards.fold<double>(0, (sum, card) => sum + _amount(card));
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          HomeSectionHeading(
            'Cartões de crédito',
            key: FinanceTourScope.maybeOf(context)?.targets.cards,
            dot: colors.purple,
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
            spacing: AppSpacing.sm,
            children: [
              if (cards.isEmpty)
                homeEmpty(
                  design,
                  _open
                      ? 'Nenhuma fatura aberta no momento'
                      : 'Nenhuma fatura fechada encontrada',
                  _open ? AppIcons.creditCardOff : AppIcons.receipt,
                  colors.surfaceMuted,
                  colors.textPrimary,
                )
              else
                SingleChildScrollView(
                  key: ValueKey(_open),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.md,
                    children: [
                      for (final card in cards)
                        _invoice(context, design, colors, card, visible),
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
    AppColorTokens colors,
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
      decoration: design.panel(color: colors.surfaceSubtle),
      padding: AppSpacing.cardInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.xs,
            children: [
              if (_open)
                AppIcon(
                  AppIcons.creditCard,
                  size: AppIconSize.md - 2,
                  color: colors.purple,
                ),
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
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: design.panel(
                    radius: AppRadius.pill,
                    color: overdue ? colors.negativeSoft : colors.warningSoft,
                    outlined: false,
                  ),
                  child: Row(
                    spacing: AppSpacing.xs,
                    children: [
                      AppIcon(
                        overdue ? AppIcons.error : AppIcons.schedule,
                        size: AppIconSize.xs,
                        color: overdue
                            ? colors.onNegativeSoft
                            : colors.onWarningSoft,
                      ),
                      Text(
                        overdue ? 'Fatura em atraso' : 'Vence hoje',
                        style: design.badge.copyWith(
                          color: overdue
                              ? colors.onNegativeSoft
                              : colors.onWarningSoft,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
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
                border: Border(top: BorderSide(color: colors.borderSubtle)),
              ),
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  AppIcon(
                    AppIcons.event,
                    size: AppIconSize.sm,
                    color: colors.textSecondary,
                  ),
                  Expanded(child: Text(dateText, style: design.body)),
                ],
              ),
            )
          else if (card.canPayInvoice)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.smAll,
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
                style: design.label.copyWith(color: colors.onPrimary),
              ),
            ),
        ],
      ),
    );
  }
}

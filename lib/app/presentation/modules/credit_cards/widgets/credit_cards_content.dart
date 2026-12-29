import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../widgets/finance_management_design.dart';
import '../../home/widgets/home_design.dart';
import 'credit_card_invoices.dart';

class CreditCardsContent extends StatelessWidget {
  const CreditCardsContent({
    super.key,
    required this.activeCards,
    required this.inactiveCards,
    required this.onAdd,
    required this.onEdit,
    required this.onPay,
    required this.isPaying,
  });

  final List<CreditCardEntity> activeCards;
  final List<CreditCardEntity> inactiveCards;
  final VoidCallback onAdd;
  final ValueChanged<CreditCardEntity> onEdit;
  final ValueChanged<CreditCardEntity> onPay;
  final bool Function(CreditCardEntity) isPaying;

  @override
  Widget build(BuildContext context) {
    final cards = [...activeCards, ...inactiveCards];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        _CardsSummary(cards: activeCards),
        const SizedBox(height: 20),
        FinanceSectionTitle(section: FinanceSection.cards, onAdd: onAdd),
        for (final card in cards) ...[
          const SizedBox(height: 12),
          _CreditCardRow(card: card, onEdit: () => onEdit(card)),
        ],
        const SizedBox(height: 20),
        CreditCardInvoices(
          cards: activeCards,
          onPay: onPay,
          isPaying: isPaying,
        ),
      ],
    );
  }
}

class _CardsSummary extends StatelessWidget {
  const _CardsSummary({required this.cards});
  final List<CreditCardEntity> cards;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    const section = FinanceSection.cards;
    final fill = design.dark
        ? section.container(design)
        : section.accent(design);
    final ink = design.dark
        ? section.onContainer(design)
        : section.onAccent(design);
    final muted = design.body.copyWith(color: ink.withValues(alpha: .85));
    final limitCents = cards.fold(0, (sum, card) => sum + card.limitCents);
    final availableCents = cards.fold(
      0,
      (sum, card) => sum + card.availableLimitCents,
    );
    final invoiceCents = cards.fold(
      0,
      (sum, card) => sum + card.openInvoiceCents + card.closedInvoiceCents,
    );

    Widget metric(String label, int cents) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(label, style: muted),
        Text(
          design.money(cents / 100, true),
          style: design.labelLarge.copyWith(color: ink),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: design.panel(
        radius: 20,
        color: fill,
        outlined: false,
        shadow: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'Limite total',
                      style: design.label.copyWith(color: muted.color),
                    ),
                    Text(
                      design.money(limitCents / 100, true),
                      style: design.style(
                        32,
                        38,
                        weight: FontWeight.w700,
                        color: ink,
                        spacing: -.5,
                      ),
                    ),
                  ],
                ),
              ),
              homeIcon(
                AppIcons.wallet,
                ink.withValues(alpha: .15),
                ink,
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: ink.withValues(alpha: .2))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(child: metric('Limite disponível', availableCents)),
                Expanded(child: metric('Total em faturas', invoiceCents)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreditCardRow extends StatelessWidget {
  const _CreditCardRow({required this.card, required this.onEdit});
  final CreditCardEntity card;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    const section = FinanceSection.cards;
    final active = card.isActive;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: design.panel(color: active ? design.surface : design.low),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              homeIcon(
                section.icon,
                active ? section.container(design) : design.high,
                active ? section.dot(design.colors) : design.muted,
                radius: 12,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: design.title,
                    ),
                    Text(
                      '${card.brand} • Final ${card.lastFourDigits}',
                      style: design.body,
                    ),
                    if (!active)
                      Text(
                        'Inativo',
                        style: design.badge.copyWith(color: design.muted),
                      ),
                  ],
                ),
              ),
              FinanceEditButton(
                section: section,
                label: 'Editar cartão',
                onPressed: onEdit,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Expanded(
                    child: Text('Limite disponível', style: design.body),
                  ),
                  Flexible(
                    child: Text(
                      design.money(card.availableLimit, true),
                      textAlign: TextAlign.end,
                      style: design.labelLarge,
                    ),
                  ),
                ],
              ),
              LinearProgressIndicator(
                value: card.usedPercentage.clamp(0, 1),
                semanticsLabel: 'Uso do limite de ${card.name}',
                minHeight: 8,
                borderRadius: AppRadius.pillAll,
                backgroundColor: design.dark ? design.high : design.container,
                color: active ? section.dot(design.colors) : design.muted,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      'Usado: ${design.money(card.usedLimit, true)}',
                      style: design.body,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      'Total: ${design.money(card.limit, true)}',
                      textAlign: TextAlign.end,
                      style: design.body,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

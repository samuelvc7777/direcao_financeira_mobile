import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../widgets/finance_management_design.dart';
import '../../../widgets/finance_management_form.dart';
import '../../home/widgets/home_design.dart';
import '../credit_cards_controller.dart';

class CreditCardFormSheet extends StatefulWidget {
  const CreditCardFormSheet({super.key, this.card, required this.controller});

  final CreditCardEntity? card;
  final CreditCardsController controller;

  @override
  State<CreditCardFormSheet> createState() => _CreditCardFormSheetState();
}

class _CreditCardFormSheetState extends State<CreditCardFormSheet> {
  static const _brands = [
    'Mastercard',
    'Visa',
    'Elo',
    'American Express',
    'Hipercard',
    'Outra',
  ];

  final _key = GlobalKey<FormState>();
  final _currency = financeCurrencyFormatter();
  late final _name = TextEditingController(text: widget.card?.name);
  late final _lastFour = TextEditingController(
    text: widget.card?.lastFourDigits,
  );
  late final _limit = TextEditingController(
    text: widget.card == null ? '' : _currency.formatDouble(widget.card!.limit),
  );
  late final _closing = TextEditingController(
    text: widget.card?.closingDay.toString(),
  );
  late final _due = TextEditingController(text: widget.card?.dueDay.toString());
  late var _brand = widget.card?.brand.isNotEmpty == true
      ? widget.card!.brand
      : _brands.first;
  late var _color = widget.card?.color ?? FinanceColorPicker.violet;

  @override
  void dispose() {
    _name.dispose();
    _lastFour.dispose();
    _limit.dispose();
    _closing.dispose();
    _due.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final design = HomeDesign(context);
    const section = FinanceSection.cards;
    final colors = context.colors;
    return Obx(() {
      final saving = widget.controller.isSubmitting.value;
      return FinanceForm(
        section: section,
        title: card == null ? section.addLabel : 'Editar cartão',
        subtitle: card == null
            ? 'Cadastre um novo cartão de crédito'
            : 'Atualize os dados do cartão',
        saveLabel: 'Salvar cartão',
        formKey: _key,
        saving: saving,
        onSave: _save,
        statusAction: card == null
            ? null
            : TextButton(
                onPressed: saving ? null : () => _toggleStatus(card),
                style: TextButton.styleFrom(
                  foregroundColor: card.isActive
                      ? colors.negative
                      : section.accent(design),
                ),
                child: Text(
                  card.isActive ? 'Desativar cartão' : 'Reativar cartão',
                ),
              ),
        fields: [
          FinanceTextField(
            label: 'Nome do cartão',
            hint: 'Ex.: Nubank Motorista',
            controller: _name,
            validator: (value) =>
                value!.trim().isEmpty ? 'Informe o nome do cartão.' : null,
          ),
          FinanceSelect(
            label: 'Bandeira',
            value: _brand,
            options: {
              for (final brand in _brands) brand: brand,
              if (!_brands.contains(_brand)) _brand: _brand,
            },
            onChanged: (brand) {
              if (brand != null) setState(() => _brand = brand);
            },
          ),
          FinanceTextField(
            label: 'Últimos 4 dígitos',
            hint: '0000',
            controller: _lastFour,
            numeric: true,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            validator: (value) => RegExp(r'^\d{4}$').hasMatch(value ?? '')
                ? null
                : 'Informe exatamente os 4 últimos dígitos do cartão.',
          ),
          FinanceTextField(
            label: 'Limite total',
            hint: 'R\$ 0,00',
            controller: _limit,
            numeric: true,
            formatters: [_currency],
            validator: (value) => (financeCents(value) ?? 0) <= 0
                ? 'Informe um limite total válido.'
                : null,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: _dayField('Dia de fechamento', 'Ex.: 12', _closing),
                  ),
                  Expanded(
                    child: _dayField('Dia de vencimento', 'Ex.: 19', _due),
                  ),
                ],
              ),
              Text(
                'O fechamento encerra a fatura. O vencimento é a data limite para pagar.',
                style: design.body,
              ),
            ],
          ),
          FinanceColorPicker(
            section: section,
            label: 'Cor do cartão',
            value: _color,
            onChanged: (color) => setState(() => _color = color),
            parseColor: widget.controller.colorFromHex,
          ),
        ],
      );
    });
  }

  Widget _dayField(
    String label,
    String hint,
    TextEditingController controller,
  ) => FinanceTextField(
    label: label,
    hint: hint,
    controller: controller,
    numeric: true,
    formatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
    validator: (value) {
      final day = int.tryParse(value ?? '') ?? 0;
      return day < 1 || day > 31 ? 'Dia entre 1 e 31.' : null;
    },
  );

  Future<void> _toggleStatus(CreditCardEntity card) async {
    final changed = await widget.controller.toggleCardStatus(card);
    if (mounted && changed && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final card = widget.card;
    final name = _name.text.trim();
    final limit = financeCents(_limit.text)!;
    final closingDay = int.parse(_closing.text);
    final dueDay = int.parse(_due.text);
    final lastFour = _lastFour.text;
    final changed = card == null
        ? await widget.controller.createCreditCard(
            name: name,
            brand: _brand,
            color: _color,
            limitCents: limit,
            closingDay: closingDay,
            dueDay: dueDay,
            lastFourDigits: lastFour,
          )
        : await widget.controller.updateCreditCard(
            id: card.id,
            name: name,
            brand: _brand,
            color: _color,
            limitCents: limit,
            closingDay: closingDay,
            dueDay: dueDay,
            lastFourDigits: lastFour,
          );
    if (mounted && changed && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }
}

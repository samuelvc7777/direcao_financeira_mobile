import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../domain/entities/bank_account_entity.dart';
import '../../../widgets/finance_management_design.dart';
import '../../../widgets/finance_management_form.dart';
import '../../home/widgets/home_design.dart';
import '../bank_accounts_controller.dart';

class BankAccountFormSheet extends StatefulWidget {
  const BankAccountFormSheet({
    super.key,
    this.account,
    required this.controller,
  });

  final BankAccountEntity? account;
  final BankAccountsController controller;

  @override
  State<BankAccountFormSheet> createState() => _BankAccountFormSheetState();
}

class _BankAccountFormSheetState extends State<BankAccountFormSheet> {
  static const _types = {
    AccountType.checking: 'Conta corrente',
    AccountType.savings: 'Poupança',
    AccountType.wallet: 'Carteira',
    AccountType.investment: 'Investimento',
    AccountType.other: 'Outro',
  };

  final _key = GlobalKey<FormState>();
  final _currency = financeCurrencyFormatter();
  late final _name = TextEditingController(text: widget.account?.name);
  late final _bank = TextEditingController(text: widget.account?.bankName);
  late final _balance = TextEditingController(
    text: widget.account == null
        ? ''
        : _currency.formatDouble(widget.account!.initialBalance),
  );
  late var _type = widget.account?.accountType ?? AccountType.checking;
  late var _color = widget.account?.color ?? FinanceColorPicker.cyan;

  @override
  void dispose() {
    _name.dispose();
    _bank.dispose();
    _balance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final design = HomeDesign(context);
    const section = FinanceSection.accounts;
    final colors = context.colors;
    return Obx(() {
      final saving = widget.controller.isSubmitting.value;
      return FinanceForm(
        section: section,
        title: account == null ? section.addLabel : 'Editar conta',
        subtitle: account == null
            ? 'Cadastre uma nova conta ou carteira'
            : 'Atualize os dados da conta',
        saveLabel: 'Salvar conta',
        formKey: _key,
        saving: saving,
        onSave: _save,
        statusAction: account == null
            ? null
            : TextButton(
                onPressed: saving ? null : () => _toggleStatus(account),
                style: TextButton.styleFrom(
                  foregroundColor: account.isActive
                      ? colors.negative
                      : section.accent(design),
                ),
                child: Text(
                  account.isActive ? 'Desativar conta' : 'Reativar conta',
                ),
              ),
        fields: [
          FinanceTextField(
            label: 'Nome da conta',
            hint: 'Ex.: Conta principal',
            controller: _name,
            validator: (value) =>
                value!.trim().isEmpty ? 'Informe o nome da conta.' : null,
          ),
          FinanceTextField(
            label: 'Banco ou instituição',
            hint: 'Ex.: Nubank, Itaú, Banco do Brasil',
            controller: _bank,
            validator: (value) => value!.trim().isEmpty
                ? 'Informe o banco ou instituição.'
                : null,
          ),
          FinanceSelect(
            label: 'Tipo de conta',
            value: _type,
            options: _types,
            onChanged: (type) {
              if (type != null) setState(() => _type = type);
            },
          ),
          FinanceTextField(
            label: 'Saldo inicial',
            hint: 'R\$ 0,00',
            controller: _balance,
            numeric: true,
            formatters: [_currency],
            validator: (value) => financeCents(value) == null
                ? 'Informe um saldo inicial válido.'
                : null,
          ),
          FinanceColorPicker(
            section: section,
            label: 'Cor da conta',
            value: _color,
            onChanged: (color) => setState(() => _color = color),
            parseColor: widget.controller.colorFromHex,
          ),
        ],
      );
    });
  }

  Future<void> _toggleStatus(BankAccountEntity account) async {
    final changed = await widget.controller.toggleAccountStatus(account);
    if (mounted && changed && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final account = widget.account;
    final name = _name.text.trim();
    final bank = _bank.text.trim();
    final balanceCents = financeCents(_balance.text)!;
    final changed = account == null
        ? await widget.controller.createBankAccount(
            name: name,
            bankName: bank,
            color: _color,
            accountType: _type,
            initialBalanceCents: balanceCents,
          )
        : await widget.controller.updateBankAccount(
            id: account.id,
            name: name,
            bankName: bank,
            color: _color,
            accountType: _type,
            initialBalanceCents: balanceCents,
          );
    if (mounted && changed && ModalRoute.isCurrentOf(context) == true) {
      Navigator.pop(context);
    }
  }
}

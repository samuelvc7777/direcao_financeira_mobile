import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/bank_account_entity.dart';
import '../../../../domain/entities/credit_card_entity.dart';
import '../../../../domain/services/invoice_payment_validator.dart';
import '../../../widgets/finance_management_design.dart';
import 'home_design.dart';

class InvoicePaymentFormResult {
  const InvoicePaymentFormResult({
    required this.bankAccount,
    required this.mode,
    this.amountCents,
  });

  final BankAccountEntity bankAccount;
  final InvoicePaymentMode mode;
  final int? amountCents;
}

typedef InvoicePaymentSubmit =
    Future<String?> Function(InvoicePaymentFormResult result);

Future<bool> showInvoicePaymentSheet({
  required BuildContext context,
  required CreditCardEntity card,
  required List<BankAccountEntity> accounts,
  required InvoicePaymentSubmit onSubmit,
}) async {
  final activeAccounts = accounts.where((account) => account.isActive).toList();
  if (activeAccounts.isEmpty) {
    Get.snackbar('Atenção', 'Cadastre uma conta antes de pagar a fatura.');
    return false;
  }

  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 448),
        barrierColor: HomeDesign(context).tone(0x8c2f3037, 0xb30d0e14),
        backgroundColor: Colors.transparent,
        builder: (context) => InvoicePaymentSheet(
          card: card,
          accounts: activeAccounts,
          onSubmit: onSubmit,
        ),
      ) ??
      false;
}

class InvoicePaymentSheet extends StatefulWidget {
  const InvoicePaymentSheet({
    super.key,
    required this.card,
    required this.accounts,
    required this.onSubmit,
  });

  final CreditCardEntity card;
  final List<BankAccountEntity> accounts;
  final InvoicePaymentSubmit onSubmit;

  @override
  State<InvoicePaymentSheet> createState() => _InvoicePaymentSheetState();
}

class _InvoicePaymentSheetState extends State<InvoicePaymentSheet> {
  final _amountController = TextEditingController();
  final _amountFormatter = CurrencyTextInputFormatter.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  BankAccountEntity? _selectedAccount;
  InvoicePaymentMode _mode = InvoicePaymentMode.total;
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final partial = _mode == InvoicePaymentMode.partial;
    const section = FinanceSection.cards;
    final field = InputDecoration(
      filled: true,
      fillColor: design.dark ? design.container : design.low,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: design.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: design.primary),
      ),
    );

    return PopScope(
      canPop: !_isSubmitting,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Material(
          color: design.dark ? design.high : design.surface,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            side: BorderSide(color: design.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: design.panel(
                        radius: 99,
                        color: design.outline,
                        outlined: false,
                      ),
                    ),
                  ),
                  _header(context, design),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      Text('Conta de origem', style: design.label),
                      DropdownButtonFormField<BankAccountEntity>(
                        key: const Key('invoice-origin-account'),
                        initialValue: _selectedAccount,
                        decoration: field,
                        dropdownColor: design.surface,
                        isExpanded: true,
                        style: design.style(14, 20),
                        hint: Text('Selecione uma conta', style: design.body),
                        items: [
                          for (final account in widget.accounts)
                            DropdownMenuItem(
                              key: ValueKey('invoice-account-${account.id}'),
                              value: account,
                              child: Text(
                                '${account.name} — ${design.money(account.currentBalance, true)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _isSubmitting
                            ? null
                            : (account) => setState(() {
                                _selectedAccount = account;
                                _errorText = null;
                              }),
                      ),
                    ],
                  ),
                  Semantics(
                    container: true,
                    label: 'Tipo de pagamento',
                    child: homeSegments(
                      design,
                      const ['Total', 'Parcial'],
                      partial ? 1 : 0,
                      _isSubmitting
                          ? null
                          : (index) => setState(() {
                              _mode = InvoicePaymentMode.values[index];
                              _errorText = null;
                            }),
                    ),
                  ),
                  if (partial)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 4,
                      children: [
                        Text('Valor do pagamento', style: design.label),
                        TextField(
                          key: const Key('invoice-partial-amount-field'),
                          controller: _amountController,
                          enabled: !_isSubmitting,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_amountFormatter],
                          decoration: field.copyWith(
                            hintText: design.money(0, true),
                          ),
                          style: design.title,
                          onChanged: (_) => setState(() => _errorText = null),
                        ),
                      ],
                    ),
                  if (_errorText case final error?)
                    Semantics(
                      key: const Key('invoice-payment-error'),
                      liveRegion: true,
                      child: Text(
                        error,
                        style: design.label.copyWith(
                          color: design.tone(0xffbc0b3b, 0xffffb2b7),
                        ),
                      ),
                    ),
                  FilledButton(
                    key: const Key('invoice-payment-confirm-button'),
                    onPressed: _isSubmitting ? null : _submit,
                    style: financeButtonStyle(
                      design,
                      section.accent(design),
                      section.onAccent(design),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        if (_isSubmitting)
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        Flexible(
                          child: Text(
                            _isSubmitting
                                ? 'Confirmando...'
                                : 'Confirmar pagamento',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, HomeDesign design) {
    final card = widget.card;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pagar fatura — ${card.name}', style: design.heading),
              Text.rich(
                TextSpan(
                  text: 'Saldo em aberto: ',
                  children: [
                    TextSpan(
                      text: design.money(card.payableInvoice, true),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                style: design.body,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Fechar pagamento',
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
          icon: Icon(Icons.close, size: 20, color: design.muted),
        ),
      ],
    );
  }

  int get _amountCents =>
      int.tryParse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
      0;

  Future<void> _submit() async {
    final account = _selectedAccount;
    if (account == null) {
      setState(() => _errorText = 'Escolha a conta de origem.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final error = await widget.onSubmit(
      InvoicePaymentFormResult(
        bankAccount: account,
        mode: _mode,
        amountCents: _mode == InvoicePaymentMode.partial ? _amountCents : null,
      ),
    );

    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _errorText = error;
      _isSubmitting = false;
    });
  }
}

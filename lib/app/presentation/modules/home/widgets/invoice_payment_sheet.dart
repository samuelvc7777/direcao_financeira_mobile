import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';

import '../../../../core/feedback/app_snackbar.dart';
import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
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
    AppSnackbar.warning('Atenção', 'Cadastre uma conta antes de pagar a fatura.');
    return false;
  }

  final colors = context.colors;
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 448),
        barrierColor: colors.scrim,
        backgroundColor: colors.transparent,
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
    final colors = context.colors;
    final partial = _mode == InvoicePaymentMode.partial;
    final field = InputDecoration(
      filled: true,
      fillColor: colors.surfaceSubtle,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: colors.transparent, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: colors.borderStrong, width: 1.5),
      ),
    );

    return PopScope(
      canPop: !_isSubmitting,
      child: AnimatedPadding(
        duration: AppMotion.fast,
        curve: AppMotion.standard,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.sheetTop,
            side: BorderSide(color: colors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.lg,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: design.panel(
                        radius: AppRadius.pill,
                        color: colors.borderSubtle,
                        outlined: false,
                      ),
                    ),
                  ),
                  _header(context, design, colors),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      Text('Conta de origem', style: design.label),
                      DropdownButtonFormField<BankAccountEntity>(
                        key: const Key('invoice-origin-account'),
                        initialValue: _selectedAccount,
                        decoration: field,
                        dropdownColor: colors.surface,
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
                      spacing: AppSpacing.xs,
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
                        style: design.label.copyWith(color: colors.negative),
                      ),
                    ),
                  FilledButton(
                    key: const Key('invoice-payment-confirm-button'),
                    onPressed: _isSubmitting ? null : _submit,
                    style: financeButtonStyle(
                      design,
                      colors.primary,
                      colors.onPrimary,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.sm,
                      children: [
                        if (_isSubmitting)
                          SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.textTertiary,
                            ),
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

  Widget _header(
    BuildContext context,
    HomeDesign design,
    AppColorTokens colors,
  ) {
    final card = widget.card;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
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
          icon: AppIcon(
            AppIcons.close,
            size: AppIconSize.md,
            color: colors.textSecondary,
          ),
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

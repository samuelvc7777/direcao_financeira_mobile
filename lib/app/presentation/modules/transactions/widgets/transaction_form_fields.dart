import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'transaction_form_theme.dart';

final _currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

String transactionCurrency(num value) => _currency.format(value);

int transactionAmountCents(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

class TransactionFormLayout extends StatelessWidget {
  const TransactionFormLayout({
    super.key,
    required this.kind,
    required this.title,
    required this.formKey,
    required this.fields,
    required this.saveLabel,
    required this.savingLabel,
    required this.isSaving,
    required this.onSave,
    this.subtitle,
    this.typeSelector,
  });

  final TransactionFormKind kind;
  final String title;
  final String? subtitle;
  final Widget? typeSelector;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final String saveLabel;
  final String savingLabel;
  final bool isSaving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final subtitle = this.subtitle;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: colors.outlineVariant.withValues(alpha: .6),
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton.outlined(
                            tooltip: 'Voltar',
                            style: IconButton.styleFrom(
                              backgroundColor: colors.formFieldSurface,
                              foregroundColor: colors.onSurface,
                              side: BorderSide(color: colors.outlineVariant),
                            ),
                            onPressed: isSaving
                                ? null
                                : () => Navigator.maybePop(context),
                            icon: const Icon(Icons.arrow_back, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: kind.container(colors),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(kind.icon, color: kind.accent(colors)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: transactionFormTitle.copyWith(
                                    color: colors.onSurface,
                                  ),
                                ),
                                if (subtitle != null)
                                  Text(
                                    subtitle,
                                    style: transactionFormCaption.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (typeSelector != null) ...[
                        const SizedBox(height: 12),
                        typeSelector!,
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Form(
                      key: formKey,
                      child: Column(
                        spacing: 16,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: fields,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: FilledButton(
                    onPressed: isSaving ? null : onSave,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSaving) ...[
                          SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(isSaving ? savingLabel : saveLabel),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TransactionFieldLabel extends StatelessWidget {
  const TransactionFieldLabel({
    super.key,
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 4,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: transactionFormLabel),
      child,
    ],
  );
}

class TransactionFormCard extends StatelessWidget {
  const TransactionFormCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.formFieldSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class TransactionAmountField extends StatelessWidget {
  const TransactionAmountField({
    super.key,
    required this.label,
    required this.controller,
    required this.accent,
  });

  final String label;
  final TextEditingController controller;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TransactionFormCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: transactionFormLabel.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: TextStyle(
                color: accent,
                fontSize: 32,
                height: 38 / 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                hintText: 'R\$ 0,00',
                hintStyle: TextStyle(color: colors.outline),
                border: UnderlineInputBorder(
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: colors.outlineVariant),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: accent, width: 2),
                ),
              ),
              inputFormatters: [
                CurrencyTextInputFormatter.currency(
                  locale: 'pt_BR',
                  symbol: 'R\$',
                ),
              ],
              validator: (value) => transactionAmountCents(value ?? '') <= 0
                  ? 'Informe um valor maior que R\$ 0,00.'
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

InputDecoration transactionFieldDecoration(
  ColorScheme colors, {
  String? hint,
  Color? accent,
  Widget? icon,
}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    filled: true,
    fillColor: colors.formFieldSurface,
    hintText: hint,
    hintStyle: TextStyle(color: colors.outline),
    isDense: true,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    prefixIcon: icon,
    prefixIconConstraints: const BoxConstraints(minWidth: 44),
    border: border(colors.outlineVariant),
    enabledBorder: border(colors.outlineVariant),
    focusedBorder: border(accent ?? colors.primary),
    errorBorder: border(colors.error),
    focusedErrorBorder: border(colors.error),
  );
}

class TransactionDescriptionField extends StatelessWidget {
  const TransactionDescriptionField({
    super.key,
    required this.controller,
    required this.hint,
    this.accent,
  });

  final TextEditingController controller;
  final String hint;
  final Color? accent;

  @override
  Widget build(BuildContext context) => TransactionFieldLabel(
    label: 'Descrição (opcional)',
    child: Semantics(
      label: 'Descrição (opcional)',
      child: TextFormField(
        controller: controller,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        style: const TextStyle(fontSize: 14),
        decoration: transactionFieldDecoration(
          Theme.of(context).colorScheme,
          hint: hint,
          accent: accent,
        ),
      ),
    ),
  );
}

class TransactionChoiceButton extends StatelessWidget {
  const TransactionChoiceButton({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.containerColor,
    required this.onPressed,
    this.icon,
    this.height = 44,
    this.segment = false,
  });

  final String label;
  final bool selected;
  final Color accent;
  final Color containerColor;
  final VoidCallback onPressed;
  final IconData? icon;
  final double height;
  final bool segment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: Size(0, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          backgroundColor: selected
              ? containerColor
              : segment
              ? Colors.transparent
              : colors.formFieldSurface,
          foregroundColor: selected ? accent : colors.onSurfaceVariant,
          side: segment
              ? null
              : BorderSide(color: selected ? accent : colors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(segment ? 8 : 12),
          ),
          textStyle: transactionFormLabel,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 4),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

class TransactionDateField extends StatelessWidget {
  const TransactionDateField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.accent,
    required this.containerColor,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final Color accent;
  final Color containerColor;

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) =>
          Theme(data: transactionFormTheme(context), child: child!),
    );
    if (date != null && context.mounted) onChanged(date);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final isToday = DateUtils.isSameDay(today, value);
    final isYesterday = DateUtils.isSameDay(yesterday, value);
    final isCustom = !isToday && !isYesterday;

    return TransactionFieldLabel(
      label: 'Data',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TransactionChoiceButton(
                  label: 'Hoje',
                  selected: isToday,
                  accent: accent,
                  containerColor: containerColor,
                  height: 40,
                  onPressed: () => onChanged(today),
                ),
              ),
              Expanded(
                child: TransactionChoiceButton(
                  label: 'Ontem',
                  selected: isYesterday,
                  accent: accent,
                  containerColor: containerColor,
                  height: 40,
                  onPressed: () => onChanged(yesterday),
                ),
              ),
              Expanded(
                child: TransactionChoiceButton(
                  label: 'Data',
                  icon: Icons.calendar_today_outlined,
                  selected: isCustom,
                  accent: accent,
                  containerColor: containerColor,
                  height: 40,
                  onPressed: () => _pickDate(context),
                ),
              ),
            ],
          ),
          if (isCustom)
            OutlinedButton(
              onPressed: () => _pickDate(context),
              child: Text(DateFormat('dd/MM/yyyy').format(value)),
            ),
        ],
      ),
    );
  }
}

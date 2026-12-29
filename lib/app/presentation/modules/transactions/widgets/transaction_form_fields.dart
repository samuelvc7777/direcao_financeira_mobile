import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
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
    final tokens = context.colors;
    final subtitle = this.subtitle;
    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.borderSubtle),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton.outlined(
                            tooltip: 'Voltar',
                            style: IconButton.styleFrom(
                              backgroundColor: tokens.surfaceSubtle,
                              foregroundColor: tokens.textPrimary,
                              side: BorderSide(color: tokens.borderSubtle),
                            ),
                            onPressed: isSaving
                                ? null
                                : () => Navigator.maybePop(context),
                            icon: const AppIcon(
                              AppIcons.arrowBack,
                              size: AppIconSize.md,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: kind.container(colors),
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: AppIcon(
                              kind.icon,
                              color: kind.accent(colors),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: transactionFormTitle.copyWith(
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                if (subtitle != null)
                                  Text(
                                    subtitle,
                                    style: transactionFormCaption.copyWith(
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (typeSelector != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        typeSelector!,
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xl,
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Form(
                      key: formKey,
                      child: Column(
                        spacing: AppSpacing.lg,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: fields,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: tokens.borderSubtle),
                    ),
                  ),
                  child: FilledButton(
                    onPressed: isSaving ? null : onSave,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: tokens.primary,
                      foregroundColor: tokens.onPrimary,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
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
                              color: tokens.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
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
    spacing: AppSpacing.xs,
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
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadius.lg,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: AppRadius.custom(radius),
        border: Border.all(color: tokens.borderSubtle),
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
    final tokens = context.colors;
    return TransactionFormCard(
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: transactionFormLabel.copyWith(color: tokens.textSecondary),
          ),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: context.appTextTheme.displayLarge?.copyWith(color: accent),
              decoration: InputDecoration(
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs,
                ),
                hintText: 'R\$ 0,00',
                hintStyle: TextStyle(color: tokens.textTertiary),
                border: UnderlineInputBorder(
                  borderSide: BorderSide(color: tokens.borderSubtle),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: tokens.borderSubtle),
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
    borderRadius: AppRadius.mdAll,
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    filled: true,
    fillColor: colors.formFieldSurface,
    hintText: hint,
    hintStyle: TextStyle(color: colors.outline),
    isDense: true,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: AppSpacing.md,
    ),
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
        style: context.appTextTheme.bodyMedium,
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
    final tokens = context.colors;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: Size(0, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 6,
          ),
          backgroundColor: selected
              ? containerColor
              : segment
              ? tokens.transparent
              : tokens.surfaceSubtle,
          foregroundColor: selected ? accent : tokens.textSecondary,
          side: segment
              ? null
              : BorderSide(color: selected ? accent : tokens.borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: segment ? AppRadius.smAll : AppRadius.mdAll,
          ),
          textStyle: transactionFormLabel,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              AppIcon(
                icon!,
                size: AppIconSize.sm,
                color: selected ? accent : tokens.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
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
        spacing: AppSpacing.sm,
        children: [
          Row(
            spacing: AppSpacing.sm,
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
                  icon: AppIcons.calendarToday,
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

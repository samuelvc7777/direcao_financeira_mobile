import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../modules/home/widgets/home_design.dart';
import 'finance_management_design.dart';

class FinanceForm extends StatelessWidget {
  const FinanceForm({
    super.key,
    required this.section,
    required this.title,
    required this.subtitle,
    required this.saveLabel,
    required this.formKey,
    required this.fields,
    required this.saving,
    required this.onSave,
    this.statusAction,
  });

  final FinanceSection section;
  final String title;
  final String subtitle;
  final String saveLabel;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final bool saving;
  final VoidCallback onSave;
  final Widget? statusAction;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    return PopScope(
      canPop: !saving,
      child: FinancePage(
        section: section,
        title: title,
        subtitle: subtitle,
        onBack: () {
          if (!saving) Navigator.maybePop(context);
        },
        footer: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.borderSubtle)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: saving ? null : onSave,
              style: financeButtonStyle(
                design,
                colors.primary,
                colors.onPrimary,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.sm,
                children: [
                  if (saving)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.textTertiary,
                      ),
                    ),
                  Flexible(child: Text(saving ? 'Salvando...' : saveLabel)),
                ],
              ),
            ),
          ),
        ),
        child: Form(
          key: formKey,
          child: AbsorbPointer(
            absorbing: saving,
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [...fields, ?statusAction],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(
  HomeDesign design, {
  String? hint,
  bool numeric = false,
}) {
  final colors = design.colors;
  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: design.style(14, 20, color: colors.textTertiary),
    filled: true,
    fillColor: colors.surfaceSubtle,
    isDense: true,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSpacing.md + 2,
      vertical: hint == null ? AppSpacing.md : (numeric ? 13 : 14),
    ),
    border: border(colors.transparent),
    enabledBorder: border(colors.transparent),
    focusedBorder: border(colors.borderStrong),
    errorBorder: border(colors.negative),
    focusedErrorBorder: border(colors.negative),
    errorStyle: design.body.copyWith(color: colors.negative),
    errorMaxLines: 3,
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, this.child);
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        ExcludeSemantics(child: Text(label, style: HomeDesign(context).label)),
        Semantics(label: label, child: child),
      ],
    );
  }
}

class FinanceTextField extends StatelessWidget {
  const FinanceTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.validator,
    this.numeric = false,
    this.formatters,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final bool numeric;
  final List<TextInputFormatter>? formatters;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return _FieldLabel(
      label,
      TextFormField(
        controller: controller,
        validator: validator,
        inputFormatters: formatters,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        textCapitalization: numeric
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        cursorColor: design.colors.primary,
        style: numeric ? design.title : design.style(14, 20),
        decoration: _fieldDecoration(design, hint: hint, numeric: numeric),
      ),
    );
  }
}

class FinanceSelect<T> extends StatelessWidget {
  const FinanceSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    return _FieldLabel(
      label,
      DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        icon: AppIcon(
          AppIcons.expandMore,
          color: colors.textPrimary,
          size: AppIconSize.md,
        ),
        dropdownColor: colors.surface,
        style: design.style(14, 20),
        decoration: _fieldDecoration(design),
        items: [
          for (final option in options.entries)
            DropdownMenuItem(
              value: option.key,
              child: Text(option.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class FinanceColorPicker extends StatelessWidget {
  const FinanceColorPicker({
    super.key,
    required this.section,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.parseColor,
  });

  static const cyan = AppPalette.entityHexCyan;
  static const blue = AppPalette.entityHexBlue;
  static const violet = AppPalette.entityHexPurple;
  static const green = AppPalette.entityHexGreen;
  static const amber = AppPalette.entityHexAmber;
  static const rose = AppPalette.entityHexRed;
  static const black = AppPalette.entityHexBlack;
  static const _labels = {
    cyan: 'Ciano',
    blue: 'Azul',
    violet: 'Roxo',
    green: 'Verde',
    amber: 'Âmbar',
    rose: 'Vermelho',
    black: 'Preto',
  };

  final FinanceSection section;
  final String value;
  final ValueChanged<String> onChanged;
  final String label;
  final Color Function(String) parseColor;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colorsTokens = design.colors;
    final colors = section == FinanceSection.accounts
        ? [black, blue, cyan, violet, green, amber, rose]
        : [black, violet, blue, cyan, rose, amber, green];
    final normalized = value.toUpperCase();
    if (normalized.isNotEmpty && !colors.contains(normalized)) {
      colors.add(normalized);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(label, style: design.label),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final color in colors)
              Semantics(
                selected: color == normalized,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: color == normalized
                        ? Border.all(
                            color: colorsTokens.borderStrong,
                            width: 2.5,
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: IconButton(
                      onPressed: () => onChanged(color),
                      tooltip: _labels[color] ?? 'Cor atual',
                      icon: AppIcon(
                        AppIcons.check,
                        size: AppIconSize.md - 2,
                        color: color == normalized
                            ? colorsTokens.contrastOn(parseColor(color))
                            : colorsTokens.transparent,
                      ),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(38),
                        padding: EdgeInsets.zero,
                        backgroundColor: parseColor(color),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

CurrencyTextInputFormatter financeCurrencyFormatter() =>
    CurrencyTextInputFormatter.currency(locale: 'pt_BR', symbol: 'R\$');

int? financeCents(String? value) {
  final text = value ?? '';
  final amount = int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
  return amount == null || !text.contains('-') ? amount : -amount;
}

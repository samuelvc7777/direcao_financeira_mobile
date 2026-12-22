import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final onPrimary = design.tone(0xffffffff, 0xff002584);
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: design.outline.withValues(alpha: .6)),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: saving ? null : onSave,
              style: financeButtonStyle(design, design.primary, onPrimary),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (saving)
                    const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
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
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  final error = design.tone(0xffbc0b3b, 0xffffb2b7);
  return InputDecoration(
    hintText: hint,
    hintStyle: design.style(14, 20, color: design.muted),
    filled: true,
    fillColor: design.surface,
    isDense: true,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: hint == null ? 12 : (numeric ? 13 : 14),
    ),
    border: border(design.outline),
    enabledBorder: border(design.outline),
    focusedBorder: border(design.primary, 2),
    errorBorder: border(error),
    focusedErrorBorder: border(error, 2),
    errorStyle: design.body.copyWith(color: error),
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
      spacing: 4,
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
        cursorColor: design.primary,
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
    return _FieldLabel(
      label,
      DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        icon: Icon(Icons.expand_more, color: design.ink, size: 20),
        dropdownColor: design.surface,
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

  static const cyan = '#06B6D4';
  static const blue = '#1E40AF';
  static const violet = '#8B5CF6';
  static const green = '#10B981';
  static const amber = '#F59E0B';
  static const rose = '#F43F5E';
  static const _labels = {
    cyan: 'Ciano',
    blue: 'Azul royal',
    violet: 'Violeta',
    green: 'Verde',
    amber: 'Âmbar',
    rose: 'Rosa',
  };

  final FinanceSection section;
  final String value;
  final ValueChanged<String> onChanged;
  final String label;
  final Color Function(String) parseColor;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = section == FinanceSection.accounts
        ? [cyan, blue, violet, green, amber, rose]
        : [violet, blue, cyan, rose, amber, green];
    final normalized = value.toUpperCase();
    if (normalized.isNotEmpty && !colors.contains(normalized)) {
      colors.add(normalized);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(label, style: design.label),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final color in colors)
              Semantics(
                selected: color == normalized,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: color == normalized
                        ? [
                            BoxShadow(color: design.primary, spreadRadius: 4),
                            BoxShadow(
                              color: design.background,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: IconButton(
                    onPressed: () => onChanged(color),
                    tooltip: _labels[color] ?? 'Cor atual',
                    icon: Icon(
                      Icons.check,
                      size: 18,
                      color: color == normalized
                          ? Colors.white
                          : Colors.transparent,
                    ),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(40),
                      padding: EdgeInsets.zero,
                      backgroundColor: parseColor(color),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

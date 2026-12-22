import 'package:flutter/material.dart';

import '../../../../domain/entities/category_entity.dart';
import 'transaction_form_fields.dart';
import 'transaction_form_theme.dart';

class TransactionSelectionField<T> extends StatelessWidget {
  const TransactionSelectionField({
    super.key,
    required this.label,
    required this.hint,
    required this.error,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.itemLabel,
    required this.icon,
    required this.accent,
    this.itemIcon,
    this.itemSubtitle,
    this.badgeColor,
    this.grid = false,
  });

  final String label;
  final String hint;
  final String error;
  final List<T> items;
  final T? value;
  final ValueChanged<T> onChanged;
  final String Function(T) itemLabel;
  final String Function(T)? itemSubtitle;
  final IconData Function(T)? itemIcon;
  final IconData icon;
  final Color accent;
  final Color? badgeColor;
  final bool grid;

  Future<T?> _pick(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      barrierColor: colors.formBackdrop,
      backgroundColor: colors.formSheetSurface,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .75,
        maxWidth: 448,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Theme(
        data: theme,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Selecionar ${label.toLowerCase()}',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      color: colors.onSurfaceVariant,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Nenhuma opção disponível.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: grid ? (items.length + 1) ~/ 2 : items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (!grid) return _option(context, items[index]);
                        final first = index * 2;
                        return IntrinsicHeight(
                          child: Row(
                            spacing: 8,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _option(context, items[first])),
                              Expanded(
                                child: first + 1 < items.length
                                    ? _option(context, items[first + 1])
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _option(BuildContext context, T item) {
    final colors = Theme.of(context).colorScheme;
    final selected = item == value;
    return _row(
      colors,
      item,
      fill: selected
          ? Color.alphaBlend(
              accent.withValues(alpha: .12),
              colors.formFieldSurface,
            )
          : colors.formFieldSurface,
      border: selected ? accent : colors.outlineVariant,
      trailing: selected && !grid ? Icons.check_circle_outline : null,
      onTap: () => Navigator.pop(context, item),
      selected: selected,
      compact: grid,
    );
  }

  Widget _row(
    ColorScheme colors,
    T? item, {
    required Color fill,
    required Color border,
    required VoidCallback onTap,
    IconData? trailing,
    bool selected = false,
    bool compact = false,
  }) {
    final subtitle = item == null ? null : itemSubtitle?.call(item);
    final rich = badgeColor != null;
    final iconWidget = Icon(
      item == null ? icon : itemIcon?.call(item) ?? icon,
      color: accent,
      size: 20,
    );
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rich ? 20 : 12),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: rich ? 12 : 9,
            ),
            child: Row(
              spacing: compact ? 8 : 12,
              children: [
                if (rich)
                  CircleAvatar(
                    radius: compact ? 18 : 20,
                    backgroundColor: badgeColor,
                    child: iconWidget,
                  )
                else
                  iconWidget,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item == null ? hint : itemLabel(item),
                        maxLines: compact ? null : 1,
                        overflow: compact ? null : TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item == null
                              ? colors.outline
                              : colors.onSurface,
                          fontSize: rich && !compact ? 16 : 14,
                          fontWeight: rich ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (subtitle != null && !compact)
                        Text(
                          subtitle,
                          style: transactionFormCaption.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (trailing != null)
                  Icon(
                    trailing,
                    size: 20,
                    color: selected ? accent : colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TransactionFieldLabel(
      label: label,
      child: FormField<T>(
        initialValue: value,
        validator: (selection) => selection == null ? error : null,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            _row(
              colors,
              value,
              fill: colors.formFieldSurface,
              border: field.hasError ? colors.error : colors.outlineVariant,
              trailing: badgeColor == null
                  ? Icons.chevron_right
                  : Icons.unfold_more,
              onTap: () async {
                FocusScope.of(context).unfocus();
                final choice = await _pick(context);
                if (choice == null || !field.mounted) return;
                onChanged(choice);
                field.didChange(choice);
                if (field.hasError) field.validate();
              },
            ),
            if (field.errorText != null)
              Text(
                field.errorText!,
                style: transactionFormCaption.copyWith(color: colors.error),
              ),
          ],
        ),
      ),
    );
  }
}

IconData transactionCategoryIcon(CategoryEntity category) =>
    switch (category.icon) {
      'car' || 'directions_car' => Icons.directions_car_outlined,
      'local_gas_station' || 'fuel' => Icons.local_gas_station_outlined,
      'build' || 'maintenance' => Icons.build_outlined,
      'food' || 'restaurant' => Icons.restaurant,
      'health' => Icons.health_and_safety_outlined,
      'home' => Icons.home_outlined,
      'education' => Icons.school_outlined,
      'transporte' => Icons.directions_bus_outlined,
      'salary' || 'work' => Icons.work_outline,
      'income' => Icons.arrow_downward,
      'expense' => Icons.arrow_upward,
      'shopping' => Icons.shopping_bag_outlined,
      _ => Icons.category_outlined,
    };

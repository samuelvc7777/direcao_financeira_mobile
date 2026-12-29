import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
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
    final tokens = context.colors;
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      barrierColor: tokens.scrim,
      backgroundColor: tokens.surface,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .75,
        maxWidth: 448,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      builder: (context) => Theme(
        data: theme,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.zero,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Selecionar ${label.toLowerCase()}',
                        style: context.appTextTheme.headlineSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      color: tokens.textSecondary,
                      onPressed: () => Navigator.pop(context),
                      icon: const AppIcon(
                        AppIcons.close,
                        size: AppIconSize.md,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      'Nenhuma opção disponível.',
                      style: context.appTextTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: grid ? (items.length + 1) ~/ 2 : items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (!grid) return _option(context, items[index]);
                        final first = index * 2;
                        return IntrinsicHeight(
                          child: Row(
                            spacing: AppSpacing.sm,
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
    final tokens = context.colors;
    final selected = item == value;
    return _row(
      context,
      tokens,
      item,
      fill: selected
          ? Color.alphaBlend(
              accent.withValues(alpha: .12),
              tokens.surfaceSubtle,
            )
          : tokens.surfaceSubtle,
      border: selected ? accent : tokens.borderSubtle,
      trailing: selected && !grid ? AppIcons.checkCircle : null,
      onTap: () => Navigator.pop(context, item),
      selected: selected,
      compact: grid,
    );
  }

  Widget _row(
    BuildContext context,
    AppColorTokens tokens,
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
    final iconWidget = AppIcon(
      item == null ? icon : itemIcon?.call(item) ?? icon,
      color: accent,
      size: AppIconSize.md,
    );
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: rich ? AppRadius.lgAll : AppRadius.mdAll,
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: rich ? AppSpacing.md : 9,
            ),
            child: Row(
              spacing: compact ? AppSpacing.sm : AppSpacing.md,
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
                        style: context.appTextTheme.bodyMedium?.copyWith(
                          color: item == null
                              ? tokens.textTertiary
                              : tokens.textPrimary,
                          fontSize: rich && !compact ? 16 : 14,
                          fontWeight: rich ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      if (subtitle != null && !compact)
                        Text(
                          subtitle,
                          style: transactionFormCaption.copyWith(
                            color: tokens.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (trailing != null)
                  AppIcon(
                    trailing,
                    size: AppIconSize.md,
                    color: selected ? accent : tokens.textSecondary,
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
    final tokens = context.colors;
    return TransactionFieldLabel(
      label: label,
      child: FormField<T>(
        initialValue: value,
        validator: (selection) => selection == null ? error : null,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            _row(
              context,
              tokens,
              value,
              fill: tokens.surfaceSubtle,
              border: field.hasError ? tokens.negative : tokens.borderSubtle,
              trailing: badgeColor == null
                  ? AppIcons.chevronRight
                  : AppIcons.unfoldMore,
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
                style: transactionFormCaption.copyWith(color: tokens.negative),
              ),
          ],
        ),
      ),
    );
  }
}

IconData transactionCategoryIcon(CategoryEntity category) =>
    switch (category.icon) {
      'car' || 'directions_car' => AppIcons.car,
      'local_gas_station' || 'fuel' => AppIcons.fuel,
      'build' || 'maintenance' => AppIcons.build,
      'food' || 'restaurant' => AppIcons.restaurant,
      'health' => AppIcons.healthAndSafety,
      'home' => AppIcons.home,
      'education' => AppIcons.school,
      'transporte' => AppIcons.bus,
      'salary' || 'work' => AppIcons.work,
      'income' => AppIcons.arrowDown,
      'expense' => AppIcons.arrowUp,
      'shopping' => AppIcons.shoppingBag,
      _ => AppIcons.category,
    };

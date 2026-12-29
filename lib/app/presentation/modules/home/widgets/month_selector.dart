import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../home_controller.dart';
import 'home_design.dart';

class MonthSelector extends GetView<HomeController> {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Obx(() {
      final month = DateFormat(
        "MMMM 'de' y",
        'pt_BR',
      ).format(controller.selectedMonth.value);
      final loading =
          controller.isLoading.value || controller.isMonthDataLoading.value;
      return Container(
        decoration: design.panel(color: colors.surfaceSubtle),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            _arrow(
              AppIcons.chevronLeft,
              'Mês anterior',
              colors,
              loading ? null : controller.previousMonth,
            ),
            Expanded(
              child: Text(
                month[0].toUpperCase() + month.substring(1),
                textAlign: TextAlign.center,
                style: design.labelLarge,
              ),
            ),
            _arrow(
              AppIcons.chevronRight,
              'Próximo mês',
              colors,
              loading ? null : controller.nextMonth,
            ),
          ],
        ),
      );
    });
  }

  Widget _arrow(
    IconData icon,
    String label,
    AppColorTokens colors,
    VoidCallback? onPressed,
  ) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    padding: EdgeInsets.zero,
    visualDensity: VisualDensity.standard,
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      fixedSize: const Size(40, 40),
      minimumSize: const Size(40, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: AppIcon(
      icon,
      size: AppIconSize.md,
      color: onPressed == null ? colors.textTertiary : colors.textPrimary,
    ),
  );
}

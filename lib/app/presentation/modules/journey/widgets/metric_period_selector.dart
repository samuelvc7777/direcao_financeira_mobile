import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../journey_controller.dart';

class MetricPeriodSelector extends GetView<JourneyController> {
  const MetricPeriodSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      children: [
        Container(
          margin: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 2.0).clamp(8.0, 16.0),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: AppIcon(AppIcons.chevronLeft, color: colors.textPrimary),
                onPressed: controller.previousDate,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Obx(
                () => Text(
                  controller.dateLabel,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: AppIcon(AppIcons.chevronRight, color: colors.textPrimary),
                onPressed: controller.nextDate,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          margin: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 2.0).clamp(8.0, 16.0),
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: colors.borderSubtle, width: 1),
          ),
          child: Obx(
            () => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildTab(
                  context,
                  'Dia',
                  AppIcons.calendarToday,
                  controller.selectedFilter.value == 'day',
                  'day',
                ),
                _buildTab(
                  context,
                  'Semana',
                  AppIcons.menuViewWeek,
                  controller.selectedFilter.value == 'week',
                  'week',
                ),
                _buildTab(
                  context,
                  'Mês',
                  AppIcons.calendarMonth,
                  controller.selectedFilter.value == 'month',
                  'month',
                ),
                _buildTab(
                  context,
                  'Ano',
                  AppIcons.calendarToday,
                  controller.selectedFilter.value == 'year',
                  'year',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTab(
    BuildContext context,
    String title,
    IconData icon,
    bool isSelected,
    String value,
  ) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.changeFilter(value),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: Responsive.vp(context, 1.0).clamp(6.0, 10.0),
          ),
          decoration: BoxDecoration(
            color: isSelected ? colors.primary : colors.transparent,
            borderRadius: AppRadius.smAll,
          ),
          child: Column(
            children: [
              AppIcon(
                icon,
                size: Responsive.sp(context, 18).clamp(16.0, 22.0),
                color: isSelected ? colors.onPrimary : colors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: textTheme.labelSmall?.copyWith(
                  color: isSelected ? colors.onPrimary : colors.textSecondary,
                  fontSize: Responsive.sp(context, 11).clamp(10.0, 13.0),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

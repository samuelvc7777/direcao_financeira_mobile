import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';

Future<void> showJourneyPeriodFilterSheet({
  required BuildContext context,
  required String selectedFilter,
  required String periodLabel,
  required VoidCallback onToday,
  required VoidCallback onWeek,
  required VoidCallback onMonth,
  required Future<void> Function() onCustomRange,
}) async {
  final choice = await showModalBottomSheet<_JourneyPeriodChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.transparent,
    builder: (context) => _JourneyPeriodFilterSheet(
      selectedFilter: selectedFilter,
      periodLabel: periodLabel,
    ),
  );

  switch (choice) {
    case _JourneyPeriodChoice.today:
      onToday();
      break;
    case _JourneyPeriodChoice.week:
      onWeek();
      break;
    case _JourneyPeriodChoice.month:
      onMonth();
      break;
    case _JourneyPeriodChoice.custom:
      await onCustomRange();
      break;
    case null:
      break;
  }
}

Future<DateTimeRange?> showJourneyCustomRangeSheet({
  required BuildContext context,
  required String periodLabel,
  DateTime? initialStart,
  DateTime? initialEnd,
}) async {
  final shouldOpenCalendar = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.transparent,
    builder: (context) => _JourneyCustomRangeSheet(periodLabel: periodLabel),
  );

  if (shouldOpenCalendar != true) {
    return null;
  }

  if (!context.mounted) {
    return null;
  }

  final initialRange = initialStart != null && initialEnd != null
      ? DateTimeRange(start: initialStart, end: initialEnd)
      : null;

  return showDateRangePicker(
    context: context,
    firstDate: DateTime(2020),
    lastDate: DateTime.now(),
    initialDateRange: initialRange,
    builder: (context, child) {
      final theme = Theme.of(context);
      final colors = context.colors;
      return Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            primary: colors.primary,
            onPrimary: colors.onPrimary,
            surface: colors.surface,
            onSurface: colors.textPrimary,
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: colors.surface,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: colors.surface,
            surfaceTintColor: colors.transparent,
            headerBackgroundColor: colors.primary,
            headerForegroundColor: colors.onPrimary,
            rangeSelectionBackgroundColor: colors.surfaceSelected,
            rangePickerBackgroundColor: colors.surface,
            dayForegroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return colors.onPrimary;
              }
              return colors.textPrimary;
            }),
            dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return colors.primary;
              }
              return null;
            }),
            todayForegroundColor: WidgetStateProperty.all(colors.primary),
            todayBorder: BorderSide(color: colors.borderStrong),
            cancelButtonStyle: TextButton.styleFrom(
              foregroundColor: colors.textSecondary,
            ),
            confirmButtonStyle: TextButton.styleFrom(
              foregroundColor: colors.primary,
            ),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          ),
        ),
        child: child!,
      );
    },
  );
}

enum _JourneyPeriodChoice { today, week, month, custom }

class _JourneyPeriodFilterSheet extends StatelessWidget {
  const _JourneyPeriodFilterSheet({
    required this.selectedFilter,
    required this.periodLabel,
  });

  final String selectedFilter;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          padding: EdgeInsets.fromLTRB(
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            12,
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            18 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.sheetTop,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              SizedBox(height: Responsive.vp(context, 1.8).clamp(12.0, 18.0)),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(
                      Responsive.sp(context, 10).clamp(8.0, 12.0),
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: AppIcon(AppIcons.tune, color: colors.primary),
                  ),
                  SizedBox(
                    width: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filtrar periodo',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colors.textPrimary,
                            fontSize: Responsive.sp(
                              context,
                              20,
                            ).clamp(18.0, 22.0),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          periodLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontSize: Responsive.sp(
                              context,
                              13,
                            ).clamp(12.0, 15.0),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: Responsive.vp(context, 2.0).clamp(14.0, 20.0)),
              _JourneyPeriodOption(
                title: 'Hoje',
                subtitle: 'Atualiza o painel com o dia atual',
                icon: AppIcons.today,
                color: colors.positive,
                softColor: colors.positiveSoft,
                isSelected: selectedFilter == 'day',
                onTap: () =>
                    Navigator.of(context).pop(_JourneyPeriodChoice.today),
              ),
              SizedBox(height: Responsive.vp(context, 1.2).clamp(8.0, 12.0)),
              _JourneyPeriodOption(
                title: 'Esta semana',
                subtitle: 'Agrupa a jornada da semana corrente',
                icon: AppIcons.dateRange,
                color: colors.primary,
                softColor: colors.surfaceMuted,
                isSelected: selectedFilter == 'week',
                onTap: () =>
                    Navigator.of(context).pop(_JourneyPeriodChoice.week),
              ),
              SizedBox(height: Responsive.vp(context, 1.2).clamp(8.0, 12.0)),
              _JourneyPeriodOption(
                title: 'Este mes',
                subtitle: 'Mostra a visao consolidada do mes atual',
                icon: AppIcons.calendarViewMonth,
                color: colors.warning,
                softColor: colors.warningSoft,
                isSelected: selectedFilter == 'month',
                onTap: () =>
                    Navigator.of(context).pop(_JourneyPeriodChoice.month),
              ),
              SizedBox(height: Responsive.vp(context, 1.2).clamp(8.0, 12.0)),
              _JourneyPeriodOption(
                title: 'Personalizado',
                subtitle: 'Escolha um intervalo especifico no calendario',
                icon: AppIcons.editCalendar,
                color: colors.purple,
                softColor: colors.purpleSoft,
                isSelected: selectedFilter == 'custom',
                onTap: () =>
                    Navigator.of(context).pop(_JourneyPeriodChoice.custom),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyCustomRangeSheet extends StatelessWidget {
  const _JourneyCustomRangeSheet({required this.periodLabel});

  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          padding: EdgeInsets.fromLTRB(
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            12,
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            18 + MediaQuery.of(context).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.sheetTop,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              SizedBox(height: Responsive.vp(context, 1.8).clamp(12.0, 18.0)),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(
                      Responsive.sp(context, 10).clamp(8.0, 12.0),
                    ),
                    decoration: BoxDecoration(
                      color: colors.purpleSoft,
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: AppIcon(
                      AppIcons.editCalendar,
                      color: colors.onPurpleSoft,
                    ),
                  ),
                  SizedBox(
                    width: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Intervalo personalizado',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colors.textPrimary,
                            fontSize: Responsive.sp(
                              context,
                              20,
                            ).clamp(18.0, 22.0),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Escolha um recorte sob medida para analisar sua jornada.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontSize: Responsive.sp(
                              context,
                              13,
                            ).clamp(12.0, 15.0),
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: Responsive.vp(context, 2.0).clamp(14.0, 20.0)),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(
                  Responsive.sp(context, 16).clamp(14.0, 18.0),
                ),
                decoration: BoxDecoration(
                  color: colors.purpleSoft,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(
                    color: colors.purple.withValues(alpha: 0.24),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: AppIcon(
                        AppIcons.calendarMonth,
                        color: colors.onPurpleSoft,
                      ),
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Periodo atual',
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.textSecondary,
                              fontSize: Responsive.sp(
                                context,
                                12,
                              ).clamp(11.0, 14.0),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            periodLabel,
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.textPrimary,
                              fontSize: Responsive.sp(
                                context,
                                15,
                              ).clamp(14.0, 17.0),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: Responsive.vp(context, 1.6).clamp(10.0, 16.0)),
              Text(
                'Voce vai escolher a data inicial e final no calendario da jornada.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: Responsive.sp(context, 12).clamp(11.0, 14.0),
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              SizedBox(height: Responsive.vp(context, 2.0).clamp(14.0, 20.0)),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.lgAll,
                    ),
                  ),
                  icon: const AppIcon(AppIcons.spark, size: 18),
                  label: Text(
                    'ESCOLHER INTERVALO',
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyPeriodOption extends StatelessWidget {
  const _JourneyPeriodOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.softColor,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color softColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: EdgeInsets.all(Responsive.sp(context, 16).clamp(14.0, 18.0)),
          decoration: BoxDecoration(
            color: isSelected ? softColor : colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: isSelected ? color : colors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isSelected ? colors.surface : softColor,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(icon, color: color, size: 20),
              ),
              SizedBox(width: Responsive.hp(context, 3.0).clamp(10.0, 14.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                        fontSize: Responsive.sp(context, 14).clamp(13.0, 16.0),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: Responsive.sp(context, 12).clamp(11.0, 14.0),
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 12.0)),
              AppIcon(
                isSelected ? AppIcons.radioChecked : AppIcons.chevronRight,
                color: isSelected ? color : colors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

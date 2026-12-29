import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../costs_gains_settings_controller.dart';
import 'costs_gains_settings_costs_tab.dart';

class CostsGainsSettingsResultTab extends StatelessWidget {
  CostsGainsSettingsResultTab({super.key, required this.controller});

  final CostsGainsSettingsController controller;
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroCard(currency: _currency, controller: controller),
        const SizedBox(height: 10),
        _MetricsGrid(currency: _currency, controller: controller),
        const SizedBox(height: 10),
        CostsGainsSettingsDetailsSection(
          currency: _currency,
          controller: controller,
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.currency, required this.controller});

  final NumberFormat currency;
  final CostsGainsSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.onInverseDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.onInverseChip,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: colors.onInverseDivider),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      AppIcons.calendarMonth,
                      color: colors.onInverseSurface,
                      size: AppIconSize.xs,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'META MENSAL',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onInverseSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.onInverseChip,
                  shape: BoxShape.circle,
                ),
                child: AppIcon(
                  AppIcons.trendingUp,
                  color: colors.onInverseSurface,
                  size: AppIconSize.md,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            currency.format(controller.monthlyGoal),
            style: textTheme.headlineSmall?.copyWith(
              color: colors.onInverseSurface,
              fontWeight: FontWeight.w800,
              height: 0.95,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Faturamento bruto necessário',
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onInverseMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.onInverseChip,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.onInverseDivider),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.onInverseDivider,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: AppIcon(
                    AppIcons.wallet,
                    color: colors.onInverseSurface,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: textTheme.bodyLarge?.copyWith(
                        color: colors.onInverseSurface,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                      children: [
                        const TextSpan(text: 'Para lucrar '),
                        TextSpan(
                          text: currency.format(controller.targetNetProfit),
                        ),
                        const TextSpan(text: '\nlíquido'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.currency, required this.controller});

  final NumberFormat currency;
  final CostsGainsSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final metrics = [
      _MetricCardData(
        title: 'Semanal',
        value: currency.format(controller.weeklyTarget),
        icon: AppIcons.calendarMonth,
        accent: colors.accentInfo,
        softBackground: colors.accentInfoSoft,
      ),
      _MetricCardData(
        title: 'Diário',
        value: currency.format(controller.dailyTarget),
        icon: AppIcons.calendarToday,
        accent: colors.positive,
        softBackground: colors.positiveSoft,
      ),
      _MetricCardData(
        title: 'Por KM',
        value: currency.format(controller.perKmTarget),
        icon: AppIcons.altRoute,
        accent: colors.teal,
        softBackground: colors.tealSoft,
      ),
      _MetricCardData(
        title: 'Por Hora',
        value: currency.format(controller.perHourTarget),
        icon: AppIcons.schedule,
        accent: colors.warning,
        softBackground: colors.warningSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 640 ? 4 : 2;
        final spacing = 6.0;
        final itemWidth = math.max(
          108.0,
          (constraints.maxWidth - (spacing * (columns - 1))) / columns,
        );

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: metrics
              .map(
                (metric) => SizedBox(
                  width: itemWidth,
                  child: _MetricCard(data: metric),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final _MetricCardData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: data.softBackground,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(
              data.icon,
              color: data.accent,
              size: AppIconSize.sm,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data.value,
            style: textTheme.titleSmall?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.title,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCardData {
  const _MetricCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    required this.softBackground,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final Color softBackground;
}

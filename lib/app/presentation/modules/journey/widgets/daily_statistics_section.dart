import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import '../journey_controller.dart';

class DailyStatisticsSection extends GetView<JourneyController> {
  const DailyStatisticsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.barChart,
                          color: colors.primary,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Estatísticas',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Obx(() {
                  String label = 'Resumo das atividades de Hoje';
                  switch (controller.selectedFilter.value) {
                    case 'week':
                      label = 'Resumo das atividades da Semana';
                      break;
                    case 'month':
                      label = 'Resumo das atividades do Mês';
                      break;
                    case 'year':
                      label = 'Resumo das atividades do Ano';
                      break;
                  }
                  return Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    _buildStatCard(
                      context,
                      icon: AppIcons.work,
                      title: 'Total de Turnos',
                      value: controller.totalShifts,
                      color: colors.primary,
                    ),
                    _buildStatCard(
                      context,
                      icon: AppIcons.schedule,
                      title: 'Tempo Total',
                      value: controller.totalTime,
                      color: colors.positive,
                    ),
                    _buildStatCard(
                      context,
                      icon: AppIcons.update,
                      title: 'Tempo Médio',
                      value: controller.averageTime,
                      color: colors.warning,
                    ),
                    _buildStatCard(
                      context,
                      icon: AppIcons.route,
                      title: 'Km Rodados',
                      value: controller.drivenKm,
                      color: colors.teal,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildFuelEstimateCard(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required RxString value,
    required Color color,
  }) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(12.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Obx(
            () => controller.isPeriodDataLoading.value
                ? const FilteredDataLoadingLine(
                    width: 76,
                    height: 16,
                    alignment: Alignment.center,
                  )
                : Text(
                    value.value,
                    style: textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFuelEstimateCard(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Obx(() {
        final settings = controller.costsGainsSettings.value;
        final hasConfig = settings != null && settings.kmPerLiter > 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.negativeSoft,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: AppIcon(
                    AppIcons.fuel,
                    color: colors.onNegativeSoft,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Estimativa de combustível gasto',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            controller.isPeriodDataLoading.value
                ? const FilteredDataLoadingLine(
                    width: 110,
                    height: 22,
                    alignment: Alignment.centerLeft,
                  )
                : Text(
                    hasConfig
                        ? controller.formatCurrency(
                            controller.operationalFuelCostsCents,
                          )
                        : '--',
                    style: textTheme.headlineSmall?.copyWith(
                      color: colors.negative,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ],
        );
      }),
    );
  }
}

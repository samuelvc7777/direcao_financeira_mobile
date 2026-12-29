import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import '../journey_controller.dart';

part 'operational_metrics_ride_analysis.dart';
part 'operational_metrics_support.dart';

final NumberFormat _currencyFormatter = NumberFormat.currency(
  locale: 'pt_BR',
  symbol: 'R\$',
);

String _formatCurrencyPtBr(int cents) => _currencyFormatter.format(cents / 100);

class OperationalMetricsSection extends StatefulWidget {
  const OperationalMetricsSection({super.key});

  @override
  State<OperationalMetricsSection> createState() =>
      _OperationalMetricsSectionState();
}

class _OperationalMetricsSectionState extends State<OperationalMetricsSection> {
  JourneyController get controller => Get.find<JourneyController>();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: AppIcon(
                    AppIcons.showChart,
                    color: colors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Métricas Operacionais',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Desempenho, ganhos e custos das suas corridas',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          fontSize: 12.5,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Obx(
                  () => controller.hasActiveShift
                      ? const _LiveBadge()
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const _OperationalSummaryWidget(),
          const SizedBox(height: 24),
          const _RideAnalysisSection(),
          _PaymentMethodsHeader(isDark: isDark),
          const _PaymentMethodsSectionBody(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _PaymentMethodsHeader extends StatelessWidget {
  const _PaymentMethodsHeader({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<JourneyController>();
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: colors.transparent,
        child: InkWell(
          onTap: controller.togglePaymentMethodSection,
          borderRadius: AppRadius.lgAll,
          child: Obx(
            () => Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: controller.isPaymentMethodSectionExpanded.value
                      ? colors.borderStrong
                      : colors.borderSubtle,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: AppIcon(
                            AppIcons.wallet,
                            color: colors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Formas de pagamento',
                                style: textTheme.titleMedium?.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              controller.isPeriodDataLoading.value
                                  ? const FilteredDataLoadingLine(
                                      width: 118,
                                      height: 13,
                                    )
                                  : Text(
                                      '${controller.totalRides.value} corridas concluidas',
                                      softWrap: true,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12.5,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Center(
                      child: AnimatedRotation(
                        turns: controller.isPaymentMethodSectionExpanded.value
                            ? -0.5
                            : 0,
                        duration: AppMotion.normal,
                        curve: AppMotion.standard,
                        child: AppIcon(
                          AppIcons.keyboardArrowDown,
                          color: colors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import '../journey_controller.dart';
import 'journey_period_filter_sheet.dart';
import 'journey_tour_targets.dart';
import 'shift_card.dart';
import 'shift_history_header.dart';
import 'shift_history_panels.dart';

class ShiftHistorySection extends GetView<JourneyController> {
  const ShiftHistorySection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final tourTargets = JourneyTourScope.maybeOf(context);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 240) {
          controller.loadMoreShifts();
        }
        return false;
      },
      child: CustomScrollView(
        key: const PageStorageKey('journey-shifts-tab'),
        physics: const ClampingScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.symmetric(
                vertical: Responsive.vp(context, 1.0).clamp(6.0, 10.0),
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.lgAll,
                border: Border.all(color: colors.borderSubtle, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Obx(
                    () => ShiftHistoryHeader(
                      key: tourTargets?.shiftHeader,
                      onOpenMetrics: () =>
                          Get.toNamed('/journey/shift-metrics'),
                      onOpenFilter: controller.isCurrentPeriodTodayFilter
                          ? () => _openPeriodFilter(context)
                          : controller.resetToTodayFilter,
                      filterLabel: controller.isCurrentPeriodTodayFilter
                          ? 'Filtrar'
                          : 'Resetar',
                      filterIcon: controller.isCurrentPeriodTodayFilter
                          ? AppIcons.calendarToday
                          : AppIcons.restart,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
                    ),
                    child: Obx(
                      () => controller.hasActiveShift
                          ? ShiftActivePanel(controller: controller)
                          : ShiftStartPanel(controller: controller),
                    ),
                  ),
                  SizedBox(
                    height: Responsive.vp(context, 3.0).clamp(20.0, 28.0),
                  ),
                  Divider(
                    color: colors.borderSubtle,
                    indent: Responsive.hp(context, 5.0).clamp(16.0, 24.0),
                    endIndent: Responsive.hp(context, 5.0).clamp(16.0, 24.0),
                  ),
                  SizedBox(
                    height: Responsive.vp(context, 2.0).clamp(12.0, 20.0),
                  ),
                  Padding(
                    key: tourTargets?.recentHistoryHeader,
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 5.0).clamp(16.0, 24.0),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Histórico recente',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: Responsive.sp(
                              context,
                              16,
                            ).clamp(14.0, 18.0),
                          ),
                        ),
                        Obx(() {
                          final state = controller.historySectionState;
                          final isLoading =
                              controller.isPeriodDataLoading.value;
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: Responsive.hp(
                                context,
                                3.0,
                              ).clamp(10.0, 14.0),
                              vertical: Responsive.vp(
                                context,
                                0.8,
                              ).clamp(4.0, 8.0),
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(
                                  AppIcons.work,
                                  size: Responsive.sp(
                                    context,
                                    14,
                                  ).clamp(12.0, 16.0),
                                  color: colors.primary,
                                ),
                                SizedBox(
                                  width: Responsive.hp(
                                    context,
                                    2.0,
                                  ).clamp(6.0, 10.0),
                                ),
                                if (isLoading)
                                  const FilteredDataLoadingLine(
                                    width: 68,
                                    height: 12,
                                  )
                                else
                                  Text(
                                    '${state.totalCount} turnos',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: colors.textPrimary,
                                      fontSize: Responsive.sp(
                                        context,
                                        12,
                                      ).clamp(10.0, 14.0),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: Responsive.vp(context, 2.0).clamp(12.0, 20.0),
                  ),
                  const SizedBox.shrink(),
                  SizedBox(
                    height: Responsive.vp(context, 2.0).clamp(12.0, 20.0),
                  ),
                ],
              ),
            ),
          ),
          Obx(() {
            final state = controller.historySectionState;
            if (controller.isPeriodDataLoading.value) {
              return const SliverList(
                delegate: SliverChildListDelegate.fixed([
                  _ShiftSkeletonCard(width: 150),
                  _ShiftSkeletonCard(width: 190),
                  _ShiftSkeletonCard(width: 130),
                ]),
              );
            }

            if (state.isEmpty) {
              return SliverToBoxAdapter(
                child: _ShiftEmptyState(
                  message: state.errorMessage ?? 'Nenhum turno encontrado',
                  onRetry: state.errorMessage != null
                      ? controller.retryJourneyData
                      : null,
                ),
              );
            }

            return SliverList.builder(
              itemCount: state.shifts.length + 1,
              itemBuilder: (context, index) {
                if (index == state.shifts.length) {
                  return _ShiftPaginationFooter(controller: controller);
                }

                final shift = state.shifts[index];
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
                  ),
                  child: ShiftCard(
                    shift: shift,
                    isDeleting: controller.isDeletingShift(shift),
                    onDelete: () => controller.requestDeleteShift(shift),
                  ),
                );
              },
            );
          }),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Future<void> _openPeriodFilter(BuildContext context) {
    return showJourneyPeriodFilterSheet(
      context: context,
      selectedFilter: controller.selectedFilter.value,
      periodLabel: controller.dateLabel,
      onToday: () => controller.applyQuickFilter('day'),
      onWeek: () => controller.applyQuickFilter('week'),
      onMonth: () => controller.applyQuickFilter('month'),
      onCustomRange: () => _pickCustomRange(context),
    );
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final DateTimeRange? picked = await showJourneyCustomRangeSheet(
      context: context,
      periodLabel: controller.dateLabel,
      initialStart: controller.customStartDate.value,
      initialEnd: controller.customEndDate.value,
    );

    if (picked != null) {
      controller.setCustomRange(picked.start, picked.end);
    }
  }
}

class _ShiftEmptyState extends StatelessWidget {
  const _ShiftEmptyState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.all(Responsive.sp(context, 32.0).clamp(24.0, 40.0)),
      child: Center(
        child: Column(
          children: [
            Text(
              message,
              style: context.appTextTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShiftSkeletonCard extends StatelessWidget {
  const _ShiftSkeletonCard({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
        vertical: Responsive.vp(context, 1.0).clamp(6.0, 10.0),
      ),
      padding: EdgeInsets.all(Responsive.sp(context, 16).clamp(12.0, 20.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          const FilteredDataLoadingLine(width: 42, height: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilteredDataLoadingLine(width: width, height: 15),
                const SizedBox(height: 8),
                const FilteredDataLoadingLine(width: 118, height: 12),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const FilteredDataLoadingLine(width: 70, height: 15),
        ],
      ),
    );
  }
}

class _ShiftPaginationFooter extends StatelessWidget {
  const _ShiftPaginationFooter({required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final state = controller.historySectionState;
      final totalCount = state.totalCount;
      final loadedCount = state.loadedCount;

      if (loadedCount == 0) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(
          Responsive.hp(context, 4.0).clamp(12.0, 20.0),
          8,
          Responsive.hp(context, 4.0).clamp(12.0, 20.0),
          0,
        ),
        child: Column(
          children: [
            Text(
              'Exibindo $loadedCount de $totalCount turnos',
              style: textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontSize: Responsive.sp(context, 12).clamp(10.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (state.isLoadingMore) ...[
              const SizedBox(height: 10),
              AppLoadingIndicator(
                size: AppLoadingSize.compact,
                accentColor: colors.primary,
                onDark: false,
              ),
            ] else if (state.hasMore) ...[
              const SizedBox(height: 10),
              Text(
                'Role para carregar mais turnos',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                  fontSize: Responsive.sp(context, 11).clamp(10.0, 13.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

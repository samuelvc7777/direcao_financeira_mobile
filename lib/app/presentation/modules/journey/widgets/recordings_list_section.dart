import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/entities/recording_entity.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import '../../../widgets/premium_access_guard.dart';
import '../journey_controller.dart';
import 'journey_period_filter_sheet.dart';
import 'journey_tour_targets.dart';

class RecordingsListSection extends GetView<JourneyController> {
  const RecordingsListSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final tourTargets = JourneyTourScope.maybeOf(context);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 240) {
          controller.loadMoreRecordings();
        }
        return false;
      },
      child: CustomScrollView(
        key: const PageStorageKey('journey-recordings-tab'),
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
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.all(
                      Responsive.sp(context, 20).clamp(16.0, 24.0),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(
                            Responsive.sp(context, 10).clamp(8.0, 12.0),
                          ),
                          decoration: BoxDecoration(
                            color: colors.negative,
                            borderRadius: AppRadius.lgAll,
                          ),
                          child: AppIcon(
                            AppIcons.videocam,
                            color: colors.onNegative,
                            size: Responsive.sp(context, 24).clamp(20.0, 28.0),
                          ),
                        ),
                        SizedBox(
                          width: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Gravacoes',
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.textPrimary,
                                  fontSize: Responsive.sp(
                                    context,
                                    20,
                                  ).clamp(18.0, 22.0),
                                ),
                              ),
                              SizedBox(height: Responsive.vp(context, 0.5)),
                              Obx(
                                () => controller.isPeriodDataLoading.value
                                    ? const FilteredDataLoadingLine(
                                        width: 92,
                                        height: 14,
                                      )
                                    : Text(
                                        controller
                                            .recordingsSectionState
                                            .periodLabel,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colors.textSecondary,
                                          fontSize: Responsive.sp(
                                            context,
                                            14,
                                          ).clamp(12.0, 16.0),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                              ),
                            ],
                          ),
                        ),
                        Obx(
                          () => InkWell(
                            onTap: controller.isCurrentPeriodTodayFilter
                                ? () => _openPeriodFilter(context)
                                : controller.resetToTodayFilter,
                            borderRadius: AppRadius.mdAll,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: Responsive.hp(
                                  context,
                                  3.0,
                                ).clamp(10.0, 14.0),
                                vertical: Responsive.vp(
                                  context,
                                  1.0,
                                ).clamp(6.0, 10.0),
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceMuted,
                                borderRadius: AppRadius.mdAll,
                              ),
                              child: Row(
                                children: [
                                  AppIcon(
                                    controller.isCurrentPeriodTodayFilter
                                        ? AppIcons.calendarToday
                                        : AppIcons.restart,
                                    size: Responsive.sp(
                                      context,
                                      16,
                                    ).clamp(14.0, 18.0),
                                    color: colors.textSecondary,
                                  ),
                                  SizedBox(
                                    width: Responsive.hp(
                                      context,
                                      2.0,
                                    ).clamp(6.0, 10.0),
                                  ),
                                  Text(
                                    controller.isCurrentPeriodTodayFilter
                                        ? 'Filtrar'
                                        : 'Resetar',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: colors.textPrimary,
                                      fontSize: Responsive.sp(
                                        context,
                                        14,
                                      ).clamp(12.0, 16.0),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
                    ),
                    child: Container(
                      key: tourTargets?.recordingsFiltersBar,
                      padding: EdgeInsets.all(
                        Responsive.sp(context, 4).clamp(2.0, 6.0),
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: Obx(() {
                        final state = controller.recordingsSectionState;
                        return Row(
                          children: [
                            _StatusTab(
                              label: 'Todos',
                              icon: AppIcons.layers,
                              color: colors.primary,
                              selectedForeground: colors.onPrimary,
                              selected: state.selectedStatusFilter == 'Todos',
                              onTap: () => controller
                                  .changeRecordingStatusFilter('Todos'),
                            ),
                            _StatusTab(
                              label: 'Gravando',
                              icon: AppIcons.fiberRecord,
                              color: colors.negative,
                              selectedForeground: colors.onNegative,
                              selected:
                                  state.selectedStatusFilter == 'Gravando',
                              onTap: () => controller
                                  .changeRecordingStatusFilter('Gravando'),
                            ),
                            _StatusTab(
                              label: 'Concluidas',
                              icon: AppIcons.checkCircle,
                              color: colors.positive,
                              selectedForeground: colors.onPositive,
                              selected:
                                  state.selectedStatusFilter == 'Concluidas',
                              onTap: () => controller
                                  .changeRecordingStatusFilter('Concluidas'),
                            ),
                            _StatusTab(
                              label: 'Falhas',
                              icon: AppIcons.error,
                              color: colors.warning,
                              selectedForeground: colors.onWarning,
                              selected: state.selectedStatusFilter == 'Falhas',
                              onTap: () => controller
                                  .changeRecordingStatusFilter('Falhas'),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                  SizedBox(
                    height: Responsive.vp(context, 1.2).clamp(8.0, 14.0),
                  ),
                  Obx(() {
                    final state = controller.recordingsSectionState;
                    if (controller.isPeriodDataLoading.value) {
                      return const Column(
                        children: [
                          _RecordingCounterSkeleton(),
                          _RecordingSkeletonCard(width: 170),
                          _RecordingSkeletonCard(width: 130),
                          _RecordingSkeletonCard(width: 190),
                        ],
                      );
                    }

                    if (state.errorMessage != null && state.isEmpty) {
                      return _RecordingsMessage(
                        icon: AppIcons.error,
                        title: 'Nao foi possivel carregar',
                        message: state.errorMessage!,
                      );
                    }

                    if (state.isEmpty) {
                      return const _RecordingsMessage(
                        icon: AppIcons.videoLibrary,
                        title: 'Nenhuma gravacao encontrada',
                        message:
                            'As gravacoes feitas pelo app aparecerao aqui.',
                      );
                    }

                    return Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: Responsive.hp(
                              context,
                              4.0,
                            ).clamp(12.0, 20.0),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${state.visibleCount} de ${state.totalVisibleCount} gravacoes',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: Responsive.vp(context, 0.8).clamp(6.0, 10.0),
                        ),
                        ...state.visibleRecordings.map(
                          (recording) => _RecordingCard(recording: recording),
                        ),
                        if (state.isLoadingMore)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: AppLoadingIndicator(
                              size: AppLoadingSize.compact,
                              accentColor: colors.negative,
                            ),
                          ),
                      ],
                    );
                  }),
                  SizedBox(
                    height: Responsive.vp(context, 1.5).clamp(10.0, 18.0),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPeriodFilter(BuildContext context) {
    showJourneyPeriodFilterSheet(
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
    final picked = await showJourneyCustomRangeSheet(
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

class _StatusTab extends StatelessWidget {
  const _StatusTab({
    required this.label,
    required this.icon,
    required this.color,
    required this.selectedForeground,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color selectedForeground;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: EdgeInsets.symmetric(
            vertical: Responsive.vp(context, 0.9).clamp(6.0, 9.0),
          ),
          decoration: BoxDecoration(
            color: selected ? color : colors.transparent,
            borderRadius: AppRadius.mdAll,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                icon,
                color: selected ? selectedForeground : colors.textSecondary,
                size: Responsive.sp(context, 16).clamp(14.0, 18.0),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appTextTheme.labelSmall?.copyWith(
                  color: selected ? selectedForeground : colors.textSecondary,
                  fontSize: Responsive.sp(context, 11).clamp(9.0, 12.0),
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordingCounterSkeleton extends StatelessWidget {
  const _RecordingCounterSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
      ),
      child: const Align(
        alignment: Alignment.centerLeft,
        child: FilteredDataLoadingLine(width: 132, height: 13),
      ),
    );
  }
}

class _RecordingSkeletonCard extends StatelessWidget {
  const _RecordingSkeletonCard({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
        vertical: Responsive.vp(context, 0.7).clamp(5.0, 8.0),
      ),
      padding: EdgeInsets.all(Responsive.sp(context, 16).clamp(12.0, 18.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          const FilteredDataLoadingLine(width: 44, height: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilteredDataLoadingLine(width: width, height: 15),
                const SizedBox(height: 9),
                const Row(
                  children: [
                    FilteredDataLoadingLine(width: 62, height: 12),
                    SizedBox(width: 10),
                    FilteredDataLoadingLine(width: 74, height: 12),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const FilteredDataLoadingLine(width: 34, height: 34),
        ],
      ),
    );
  }
}

class _RecordingCard extends GetView<JourneyController> {
  const _RecordingCard({required this.recording});

  final RecordingEntity recording;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = _RecordingStatusData.from(recording.status, colors);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
        vertical: Responsive.vp(context, 0.7).clamp(5.0, 8.0),
      ),
      padding: EdgeInsets.all(Responsive.sp(context, 16).clamp(12.0, 18.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: recording.isActive ? status.color : colors.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: Responsive.sp(context, 44).clamp(38.0, 48.0),
            height: Responsive.sp(context, 44).clamp(38.0, 48.0),
            decoration: BoxDecoration(
              color: status.softColor,
              borderRadius: AppRadius.mdAll,
            ),
            child: AppIcon(status.icon, color: status.color),
          ),
          SizedBox(width: Responsive.hp(context, 3.0).clamp(10.0, 16.0)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatDateTime(recording.startedAt),
                        style: context.appTextTheme.titleSmall?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _InfoChip(
                      icon: AppIcons.timer,
                      label: _formatDuration(recording.durationSeconds),
                    ),
                    _InfoChip(
                      icon: AppIcons.storage,
                      label: _formatBytes(recording.fileSizeBytes),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: 'Abrir gravacao',
                onPressed: recording.isActive
                    ? null
                    : () => PremiumAccessGuard().run(
                        () => controller.openRecording(recording),
                      ),
                icon: const AppIcon(AppIcons.playCircle),
                color: colors.primary,
              ),
              Obx(() {
                final deleting =
                    controller.deletingRecordingId.value == recording.id;
                return IconButton(
                  tooltip: 'Excluir gravacao',
                  onPressed: deleting
                      ? null
                      : () => PremiumAccessGuard().run(
                          () => controller.requestDeleteRecording(recording),
                        ),
                  icon: deleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const AppIcon(AppIcons.delete),
                  color: colors.negative,
                );
              }),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final _RecordingStatusData status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.softColor,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        status.label,
        style: context.appTextTheme.labelSmall?.copyWith(
          color: status.color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 14, color: colors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: context.appTextTheme.bodySmall?.copyWith(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RecordingsMessage extends StatelessWidget {
  const _RecordingsMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    return Padding(
      padding: EdgeInsets.all(Responsive.sp(context, 24).clamp(18.0, 28.0)),
      child: Column(
        children: [
          AppIcon(
            icon,
            size: Responsive.sp(context, 42).clamp(34.0, 48.0),
            color: colors.textTertiary,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RecordingStatusData {
  const _RecordingStatusData({
    required this.label,
    required this.color,
    required this.softColor,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color softColor;
  final IconData icon;

  factory _RecordingStatusData.from(String status, AppColorTokens colors) {
    switch (status.toUpperCase()) {
      case RecordingStatus.recording:
        return _RecordingStatusData(
          label: 'Gravando',
          color: colors.onNegativeSoft,
          softColor: colors.negativeSoft,
          icon: AppIcons.fiberRecord,
        );
      case RecordingStatus.failed:
        return _RecordingStatusData(
          label: 'Falhou',
          color: colors.onWarningSoft,
          softColor: colors.warningSoft,
          icon: AppIcons.error,
        );
      default:
        return _RecordingStatusData(
          label: 'Concluida',
          color: colors.onPositiveSoft,
          softColor: colors.positiveSoft,
          icon: AppIcons.checkCircle,
        );
    }
  }
}

String _formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _formatDuration(int seconds) {
  if (seconds <= 0) {
    return '00:00';
  }
  final minutes = seconds ~/ 60;
  final remainingSeconds = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
}

String _formatBytes(int bytes) {
  if (bytes <= 0) {
    return '--';
  }
  final mb = bytes / (1024 * 1024);
  if (mb >= 1) {
    return '${mb.toStringAsFixed(1)} MB';
  }
  return '${(bytes / 1024).toStringAsFixed(0)} KB';
}

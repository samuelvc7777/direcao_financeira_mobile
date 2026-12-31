import 'ride_details_models.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/entities/ride_entity.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../../../widgets/filtered_data_loading_overlay.dart';
import '../../../widgets/premium_access_guard.dart';
import '../journey_controller.dart';
import 'journey_period_filter_sheet.dart';
import 'journey_tour_targets.dart';

class RidesListSection extends GetView<JourneyController> {
  const RidesListSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final tourTargets = JourneyTourScope.maybeOf(context);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 240) {
          controller.loadMoreRides();
        }
        return false;
      },
      child: CustomScrollView(
        key: const PageStorageKey('journey-rides-tab'),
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
                  Padding(
                    padding: EdgeInsets.all(
                      Responsive.sp(context, 20).clamp(16.0, 24.0),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(
                                  Responsive.sp(context, 10).clamp(8.0, 12.0),
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: AppRadius.lgAll,
                                ),
                                child: AppIcon(
                                  AppIcons.car,
                                  color: colors.onPrimary,
                                  size: Responsive.sp(
                                    context,
                                    24,
                                  ).clamp(20.0, 28.0),
                                ),
                              ),
                              SizedBox(
                                width: Responsive.hp(
                                  context,
                                  4.0,
                                ).clamp(12.0, 20.0),
                              ),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Corridas',
                                      style: textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colors.textPrimary,
                                        fontSize: Responsive.sp(
                                          context,
                                          20,
                                        ).clamp(18.0, 22.0),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    SizedBox(
                                      height: Responsive.vp(context, 0.5),
                                    ),
                                    Text(
                                      'Período atual',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colors.textSecondary,
                                        fontSize: Responsive.sp(
                                          context,
                                          14,
                                        ).clamp(12.0, 16.0),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: AppIcon(
                                AppIcons.barChart,
                                color: colors.textSecondary,
                                size: Responsive.sp(
                                  context,
                                  24,
                                ).clamp(20.0, 28.0),
                              ),
                              onPressed: () {
                                Get.toNamed('/journey/metrics');
                              },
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
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
                    ),
                    child: Container(
                      key: tourTargets?.ridesFiltersBar,
                      padding: EdgeInsets.all(
                        Responsive.sp(context, 4).clamp(2.0, 6.0),
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSubtle,
                        borderRadius: AppRadius.lgAll,
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Obx(() {
                        final state = controller.ridesSectionState;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildTab(
                              context,
                              'Todos',
                              AppIcons.layers,
                              state.selectedStatusFilter == 'Todos',
                              colors.primary,
                              colors.onPrimary,
                            ),
                            _buildTab(
                              context,
                              'Pendentes',
                              AppIcons.hourglassEmpty,
                              state.selectedStatusFilter == 'Pendentes',
                              colors.warning,
                              colors.onWarning,
                            ),
                            _buildTab(
                              context,
                              'Finalizados',
                              AppIcons.checkCircle,
                              state.selectedStatusFilter == 'Finalizados',
                              colors.positive,
                              colors.onPositive,
                            ),
                            _buildTab(
                              context,
                              'Cancelados',
                              AppIcons.cancel,
                              state.selectedStatusFilter == 'Cancelados',
                              colors.negative,
                              colors.onNegative,
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                  SizedBox(
                    height: Responsive.vp(context, 2.0).clamp(12.0, 20.0),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 5.0).clamp(16.0, 24.0),
                    ),
                    child: Obx(() {
                      final state = controller.ridesSectionState;
                      final isLoading = controller.isPeriodDataLoading.value;
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: Responsive.hp(
                            context,
                            3.0,
                          ).clamp(10.0, 14.0),
                          vertical: Responsive.vp(context, 0.8).clamp(4.0, 8.0),
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.car,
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
                                width: 78,
                                height: 12,
                              )
                            else
                              Text(
                                '${state.totalVisibleCount} corridas',
                                style: textTheme.labelMedium?.copyWith(
                                  color: colors.textPrimary,
                                  fontSize: Responsive.sp(
                                    context,
                                    12,
                                  ).clamp(10.0, 14.0),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            const Spacer(),
                            if (isLoading)
                              const FilteredDataLoadingLine(
                                width: 88,
                                height: 12,
                                alignment: Alignment.centerRight,
                              )
                            else
                              Text(
                                state.periodLabel,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colors.textSecondary,
                                  fontSize: Responsive.sp(
                                    context,
                                    12,
                                  ).clamp(10.0, 14.0),
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      );
                    }),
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
            final state = controller.ridesSectionState;
            if (controller.isPeriodDataLoading.value) {
              return const SliverList(
                delegate: SliverChildListDelegate.fixed([
                  _RideSkeletonCard(width: 150),
                  _RideSkeletonCard(width: 190),
                  _RideSkeletonCard(width: 130),
                ]),
              );
            }

            if (state.isEmpty) {
              return SliverToBoxAdapter(
                child: _RidesEmptyState(
                  message: state.errorMessage ?? 'Nenhuma corrida encontrada',
                  onRetry: state.errorMessage != null
                      ? controller.retryJourneyData
                      : null,
                ),
              );
            }

            final items = _RideListItem.buildFrom(state.visibleRides);
            return SliverList.builder(
              itemCount: items.length + 1,
              itemBuilder: (context, index) {
                if (index == items.length) {
                  return _RidePaginationFooter(controller: controller);
                }

                final item = items[index];
                if (item.isHeader) {
                  return _RideDateHeader(date: item.dateLabel!);
                }

                final ride = item.ride!;
                return _RideHistoryCard(
                  ride: ride,
                  onTap: () => _showRideActions(context, ride),
                  formatCurrency: controller.formatCurrency,
                );
              },
            );
          }),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    String title,
    IconData icon,
    bool isSelected,
    Color selectedColor,
    Color selectedForeground,
  ) {
    final colors = context.colors;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.changeRideStatusFilter(title),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: Responsive.vp(context, 1.5).clamp(8.0, 14.0),
          ),
          decoration: BoxDecoration(
            color: isSelected ? selectedColor : colors.transparent,
            borderRadius: AppRadius.mdAll,
          ),
          child: Column(
            children: [
              AppIcon(
                icon,
                size: Responsive.sp(context, 20).clamp(18.0, 22.0),
                color: isSelected ? selectedForeground : colors.textSecondary,
              ),
              SizedBox(height: Responsive.vp(context, 0.5).clamp(2.0, 6.0)),
              Text(
                title,
                style: context.appTextTheme.labelSmall?.copyWith(
                  color: isSelected ? selectedForeground : colors.textSecondary,
                  fontSize: Responsive.sp(context, 10).clamp(8.0, 12.0),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRideActions(BuildContext context, RideEntity ride) async {
    final action = await showModalBottomSheet<_RideAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.transparent,
      builder: (context) => _RideActionsSheet(
        ride: ride,
        formatCurrency: controller.formatCurrency,
      ),
    );

    if (action == _RideAction.details) {
      controller.openRideDetails(ride);
      return;
    }

    if (action == _RideAction.delete) {
      await PremiumAccessGuard().run(() => controller.requestDeleteRide(ride));
    }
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

class _RidesEmptyState extends StatelessWidget {
  const _RidesEmptyState({required this.message, required this.onRetry});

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

class _RideListItem {
  const _RideListItem._({this.dateLabel, this.ride});

  const _RideListItem.header(String dateLabel) : this._(dateLabel: dateLabel);

  const _RideListItem.ride(RideEntity ride) : this._(ride: ride);

  final String? dateLabel;
  final RideEntity? ride;

  bool get isHeader => dateLabel != null;

  static List<_RideListItem> buildFrom(List<RideEntity> rides) {
    final items = <_RideListItem>[];
    final groupsByDate = <String, _RideDateGroup>{};

    for (final ride in rides) {
      final dateLabel = _normalizedRideDate(ride);
      groupsByDate
          .putIfAbsent(dateLabel, () => _RideDateGroup(dateLabel))
          .add(ride);
    }

    final groups = groupsByDate.values.toList()
      ..sort((a, b) => b.sortDate.compareTo(a.sortDate));

    for (final group in groups) {
      items.add(_RideListItem.header(group.dateLabel));
      items.addAll(group.rides.map(_RideListItem.ride));
    }

    return items;
  }

  static String _normalizedRideDate(RideEntity ride) {
    final rawDate = ride.date.trim();
    if (rawDate.isNotEmpty) {
      return rawDate;
    }

    final createdAt = ride.createdAt?.toLocal();
    if (createdAt == null) {
      return 'Sem data';
    }

    return '${createdAt.day.toString().padLeft(2, '0')}/'
        '${createdAt.month.toString().padLeft(2, '0')}/'
        '${createdAt.year}';
  }
}

class _RideDateGroup {
  _RideDateGroup(this.dateLabel);

  final String dateLabel;
  final rides = <RideEntity>[];
  DateTime sortDate = DateTime.fromMillisecondsSinceEpoch(0);

  void add(RideEntity ride) {
    rides.add(ride);
    final candidate = ride.createdAt?.toLocal() ?? _parseDateLabel(dateLabel);
    if (candidate != null && candidate.isAfter(sortDate)) {
      sortDate = candidate;
    }
  }

  static DateTime? _parseDateLabel(String dateLabel) {
    final parts = dateLabel.split('/');
    if (parts.length < 2) {
      return null;
    }

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = parts.length >= 3
        ? int.tryParse(parts[2])
        : DateTime.now().year;

    if (day == null || month == null || year == null) {
      return null;
    }

    return DateTime(year, month, day);
  }
}

class _RideDateHeader extends StatelessWidget {
  const _RideDateHeader({required this.date});

  final String date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Responsive.hp(context, 4.0).clamp(12.0, 20.0),
        Responsive.vp(context, 1.2).clamp(8.0, 12.0),
        Responsive.hp(context, 4.0).clamp(12.0, 20.0),
        Responsive.vp(context, 0.2).clamp(2.0, 4.0),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
              vertical: Responsive.vp(context, 0.7).clamp(5.0, 8.0),
            ),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  AppIcons.calendarToday,
                  size: Responsive.sp(context, 14).clamp(12.0, 16.0),
                  color: colors.primary,
                ),
                SizedBox(width: Responsive.hp(context, 1.4).clamp(5.0, 8.0)),
                Text(
                  date,
                  style: context.appTextTheme.labelMedium?.copyWith(
                    color: colors.textPrimary,
                    fontSize: Responsive.sp(context, 12).clamp(11.0, 14.0),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 12.0)),
          Expanded(child: Divider(color: colors.borderSubtle, height: 1)),
        ],
      ),
    );
  }
}

enum _RideAction { details, delete }

String _rideDateTimeLabel(RideEntity ride) {
  final date = _RideListItem._normalizedRideDate(ride);
  final time = ride.time.trim();

  if (time.isEmpty) {
    return date;
  }

  return '$date às $time';
}

class _RideActionsSheet extends StatelessWidget {
  const _RideActionsSheet({required this.ride, required this.formatCurrency});

  final RideEntity ride;
  final String Function(int) formatCurrency;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.sheetTop,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: AppIcon(AppIcons.carFilled, color: colors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_rideDateTimeLabel(ride)} - ${formatCurrency(ride.grossValueCents)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ride.passenger,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _RideActionTile(
                icon: AppIcons.receipt,
                title: 'Ver detalhes',
                subtitle: 'Abrir resumo completo da corrida',
                color: colors.primary,
                softColor: colors.surfaceMuted,
                onTap: () => Navigator.of(context).pop(_RideAction.details),
              ),
              const SizedBox(height: 10),
              _RideActionTile(
                icon: AppIcons.delete,
                title: 'Excluir corrida',
                subtitle: 'Remover esta corrida do historico',
                color: colors.onNegativeSoft,
                softColor: colors.negativeSoft,
                onTap: () => Navigator.of(context).pop(_RideAction.delete),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RideSkeletonCard extends StatelessWidget {
  const _RideSkeletonCard({required this.width});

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
      child: Column(
        children: [
          Row(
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
              const FilteredDataLoadingLine(width: 72, height: 16),
            ],
          ),
          const SizedBox(height: 14),
          const FilteredDataLoadingLine(width: double.infinity, height: 12),
          const SizedBox(height: 8),
          const FilteredDataLoadingLine(width: double.infinity, height: 12),
        ],
      ),
    );
  }
}

class _RideActionTile extends StatelessWidget {
  const _RideActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.softColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color softColor;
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              AppIcon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.chevronRight, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _RidePaginationFooter extends StatelessWidget {
  const _RidePaginationFooter({required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Obx(() {
      final state = controller.ridesSectionState;
      final visibleCount = state.visibleCount;

      if (visibleCount == 0) {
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
              'Exibindo $visibleCount corridas',
              style: context.appTextTheme.bodySmall?.copyWith(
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
            ],
          ],
        ),
      );
    });
  }
}

class _RideHistoryCard extends StatelessWidget {
  final RideEntity ride;
  final VoidCallback onTap;
  final String Function(int) formatCurrency;

  const _RideHistoryCard({
    required this.ride,
    required this.onTap,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final status = RideStatusData.from(ride.status, colors);
    final statusColor = status.color;
    final statusIcon = switch (ride.status) {
      'PENDING' => AppIcons.hourglassEmpty,
      'FINISHED' => AppIcons.checkCircle,
      'ACCEPTED' || 'IN_PROGRESS' || 'AWAITING_PAYMENT' => AppIcons.car,
      _ => AppIcons.cancel,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(
                          Responsive.sp(context, 8).clamp(6.0, 10.0),
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: AppIcon(
                          AppIcons.car,
                          size: Responsive.sp(context, 24).clamp(20.0, 28.0),
                          color: ride.appName.toLowerCase() == 'uber'
                              ? colors.textPrimary
                              : colors.warning,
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
                              ride.appName,
                              style: textTheme.titleMedium?.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: Responsive.sp(
                                  context,
                                  16,
                                ).clamp(14.0, 18.0),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _rideDateTimeLabel(ride),
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                                fontSize: Responsive.sp(
                                  context,
                                  12,
                                ).clamp(10.0, 14.0),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 12.0)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatCurrency(ride.grossValueCents),
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.positive,
                        fontWeight: FontWeight.bold,
                        fontSize: Responsive.sp(context, 16).clamp(14.0, 18.0),
                      ),
                    ),
                    SizedBox(
                      height: Responsive.vp(context, 0.5).clamp(2.0, 6.0),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Responsive.hp(
                          context,
                          2.0,
                        ).clamp(6.0, 10.0),
                        vertical: Responsive.vp(context, 0.2).clamp(2.0, 4.0),
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            statusIcon,
                            size: Responsive.sp(context, 10).clamp(8.0, 12.0),
                            color: statusColor,
                          ),
                          SizedBox(
                            width: Responsive.hp(context, 1.0).clamp(4.0, 6.0),
                          ),
                          Text(
                            status.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                              fontSize: Responsive.sp(
                                context,
                                10,
                              ).clamp(8.0, 12.0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: Responsive.vp(context, 2.0).clamp(12.0, 20.0)),
            _RideRouteRow(icon: AppIcons.location, text: ride.origin),
            if (_hasRideType) ...[
              SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
              _RideTypeChip(label: ride.rideType!.trim()),
            ],
            SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
            _RideRouteRow(icon: AppIcons.flag, text: ride.destination),
            SizedBox(height: Responsive.vp(context, 1.0).clamp(6.0, 10.0)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.person,
                        size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                        color: colors.textSecondary,
                      ),
                      SizedBox(
                        width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                      ),
                      Expanded(
                        child: Text(
                          ride.passenger,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontSize: Responsive.sp(
                              context,
                              14,
                            ).clamp(12.0, 16.0),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 12.0)),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.schedule,
                      size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                      color: colors.textSecondary,
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 1.0).clamp(4.0, 6.0),
                    ),
                    Text(
                      '${ride.durationMinutes}min',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: Responsive.sp(context, 14).clamp(12.0, 16.0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasRideType => ride.rideType?.trim().isNotEmpty == true;
}

class _RideTypeChip extends StatelessWidget {
  const _RideTypeChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppIcon(
          AppIcons.altRoute,
          size: Responsive.sp(context, 16).clamp(14.0, 18.0),
          color: colors.primary,
        ),
        SizedBox(width: Responsive.hp(context, 2.0).clamp(6.0, 10.0)),
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.hp(context, 2.0).clamp(8.0, 12.0),
              vertical: Responsive.vp(context, 0.4).clamp(3.0, 6.0),
            ),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.appTextTheme.labelMedium?.copyWith(
                color: colors.textPrimary,
                fontSize: Responsive.sp(context, 12).clamp(10.0, 14.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RideRouteRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RideRouteRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppIcon(
          icon,
          size: Responsive.sp(context, 16).clamp(14.0, 18.0),
          color: colors.textSecondary,
        ),
        SizedBox(width: Responsive.hp(context, 2.0).clamp(6.0, 10.0)),
        Expanded(
          child: Text(
            text,
            style: context.appTextTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: Responsive.sp(context, 14).clamp(12.0, 16.0),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

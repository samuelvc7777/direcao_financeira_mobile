import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/goal_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';
import 'finance_tour.dart';

class GoalsSection extends GetView<HomeController> {
  const GoalsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Obx(() {
      final goals = controller.goals;
      final visible = controller.isBalanceVisible.value;
      final completed = goals.where((goal) => goal.isCompleted).length;
      final overall = goals.isEmpty
          ? 0.0
          : goals.fold<double>(
                  0,
                  (sum, goal) => sum + goal.cappedProgressRatio,
                ) /
                goals.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          HomeSectionHeading(
            'Minhas metas',
            key: FinanceTourScope.maybeOf(context)?.targets.goals,
            dot: colors.warning,
            onPressed: () => PremiumAccessGuard().run(controller.openGoals),
          ),
          if (goals.isEmpty)
            homeEmpty(
              design,
              'Nenhuma meta cadastrada ainda',
              AppIcons.flag,
              colors.warningSoft,
              colors.onWarningSoft,
              title: 'Minhas metas',
            )
          else
            Container(
              padding: AppSpacing.cardInsets,
              decoration: design.panel(
                radius: AppRadius.md,
                color: colors.surfaceSubtle,
              ),
              child: Column(
                spacing: AppSpacing.md,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: design.panel(
                      radius: AppRadius.sm,
                      color: colors.warningSoft,
                      outlined: false,
                    ),
                    child: Row(
                      spacing: AppSpacing.md,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppSpacing.sm,
                            children: [
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Progresso geral',
                                    style: design.labelLarge,
                                  ),
                                  _badge(
                                    design,
                                    colors,
                                    '$completed de ${goals.length} concluídas',
                                    success: true,
                                  ),
                                ],
                              ),
                              _progress(
                                overall,
                                colors.surface,
                                8,
                                color: colors.warning,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(_percent(overall), style: design.headline),
                            Text('acumulado', style: design.body),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final goal in goals.take(3))
                        _goal(design, colors, goal, visible),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _goal(
    HomeDesign design,
    AppColorTokens colors,
    GoalEntity goal,
    bool visible,
  ) {
    final remaining = (goal.targetAmount - goal.currentAmount).clamp(
      0,
      double.infinity,
    );
    final name = goal.name.toLowerCase();
    final reached = goal.isCompleted || goal.isReached;
    final icon = switch (name) {
      _ when name.contains('reserva') => AppIcons.shield,
      _ when name.contains('pneu') => AppIcons.tireRepair,
      _ when name.contains('manutenção') || name.contains('manutencao') =>
        AppIcons.build,
      _ => AppIcons.flag,
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: design.panel(radius: AppRadius.sm, color: colors.surface),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              homeIcon(
                icon,
                reached ? colors.positiveSoft : colors.warningSoft,
                reached ? colors.onPositiveSoft : colors.onWarningSoft,
                size: 36,
                iconSize: AppIconSize.md - 2,
                radius: AppRadius.sm,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: design.labelLarge,
                    ),
                    Text(
                      reached
                          ? 'Meta atingida'
                          : 'Faltam ${design.money(remaining, visible)}',
                      style: reached
                          ? design.body.copyWith(color: colors.positive)
                          : design.body,
                    ),
                  ],
                ),
              ),
              _badge(
                design,
                colors,
                _percent(goal.cappedProgressRatio),
                success: reached,
                showIcon: false,
              ),
            ],
          ),
          _progress(
            goal.cappedProgressRatio,
            colors.surfaceMuted,
            8,
            color: reached ? colors.positive : colors.warning,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Flexible(
                child: Text(
                  design.money(goal.currentAmount, visible),
                  style: design.label,
                ),
              ),
              Flexible(
                child: Text(
                  'Meta: ${design.money(goal.targetAmount, visible)}',
                  textAlign: TextAlign.end,
                  style: design.body,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _percent(double progress) => '${(progress * 100).round()}%';

  Widget _progress(
    double value,
    Color track,
    double height, {
    required Color color,
  }) => LinearProgressIndicator(
    value: value,
    minHeight: height,
    borderRadius: AppRadius.pillAll,
    backgroundColor: track,
    color: color,
    stopIndicatorRadius: 0,
    trackGap: 0,
  );

  Widget _badge(
    HomeDesign design,
    AppColorTokens colors,
    String label, {
    bool success = false,
    bool showIcon = true,
  }) => Container(
    decoration: design.panel(
      radius: AppRadius.pill,
      color: success ? colors.positiveSoft : colors.warningSoft,
      outlined: false,
    ),
    padding: EdgeInsets.symmetric(
      horizontal: showIcon ? AppSpacing.sm : AppSpacing.sm + 2,
      vertical: AppSpacing.xxs,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        if (success && showIcon)
          AppIcon(
            AppIcons.checkCircle,
            size: AppIconSize.xs,
            color: colors.onPositiveSoft,
          ),
        Text(
          label,
          style: design.badge.copyWith(
            color: success ? colors.onPositiveSoft : colors.onWarningSoft,
          ),
        ),
      ],
    ),
  );
}

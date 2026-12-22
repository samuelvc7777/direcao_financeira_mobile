import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/goal_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';

class GoalsSection extends GetView<HomeController> {
  const GoalsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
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
        spacing: 12,
        children: [
          HomeSectionHeading(
            'Minhas metas',
            dot: HomeDesign.amber,
            onPressed: () => PremiumAccessGuard().run(controller.openGoals),
          ),
          if (goals.isEmpty)
            homeEmpty(
              design,
              'Nenhuma meta cadastrada ainda',
              Icons.flag_outlined,
              design.goal,
              design.onGoal,
              title: 'Minhas metas',
            )
          else
            Container(
              padding: const EdgeInsets.all(17),
              decoration: design.panel(radius: 20),
              child: Column(
                spacing: 12,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: design.panel(
                      color: Color.alphaBlend(
                        design.goal.withValues(alpha: design.dark ? .5 : .6),
                        design.surface,
                      ),
                      outlined: false,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Progresso geral',
                                    style: design.labelLarge,
                                  ),
                                  _badge(
                                    design,
                                    '$completed de ${goals.length} concluídas',
                                    success: true,
                                  ),
                                ],
                              ),
                              _progress(
                                overall,
                                design.dark ? design.high : design.surface,
                                8,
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
                    spacing: 8,
                    children: [
                      for (final goal in goals.take(3))
                        _goal(design, goal, visible),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }

  Widget _goal(HomeDesign design, GoalEntity goal, bool visible) {
    final remaining = (goal.targetAmount - goal.currentAmount).clamp(
      0,
      double.infinity,
    );
    final name = goal.name.toLowerCase();
    final reached = goal.isCompleted || goal.isReached;
    final icon = switch (name) {
      _ when name.contains('reserva') => Icons.shield_outlined,
      _ when name.contains('pneu') => Icons.tire_repair_outlined,
      _ when name.contains('manutenção') || name.contains('manutencao') =>
        Icons.build_outlined,
      _ => Icons.flag_outlined,
    };
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: design.panel(
        color: Color.alphaBlend(
          (design.dark ? design.high : design.low).withValues(
            alpha: design.dark ? .5 : .7,
          ),
          design.surface,
        ),
        border: design.outline.withValues(alpha: design.dark ? 1 : .6),
      ),
      child: Column(
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              homeIcon(
                icon,
                reached ? design.income : design.goal,
                reached ? design.onIncome : design.onGoal,
                size: 36,
                iconSize: 18,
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
                          ? design.body.copyWith(
                              color: design.tone(0xff006c49, 0xff4edea3),
                            )
                          : design.body,
                    ),
                  ],
                ),
              ),
              _badge(
                design,
                _percent(goal.cappedProgressRatio),
                success: reached,
                showIcon: false,
              ),
            ],
          ),
          _progress(
            goal.cappedProgressRatio,
            design.dark ? design.high : design.container,
            10,
            color: reached ? HomeDesign.green : HomeDesign.amber,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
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
    Color color = HomeDesign.amber,
  }) => LinearProgressIndicator(
    value: value,
    minHeight: height,
    borderRadius: BorderRadius.circular(99),
    backgroundColor: track,
    color: color,
    stopIndicatorRadius: 0,
    trackGap: 0,
  );

  Widget _badge(
    HomeDesign design,
    String label, {
    bool success = false,
    bool showIcon = true,
  }) => Container(
    decoration: design.panel(
      radius: 99,
      color: success ? design.income : design.goal,
      outlined: false,
    ),
    padding: EdgeInsets.symmetric(horizontal: showIcon ? 8 : 10, vertical: 2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (success && showIcon)
          Icon(Icons.check_circle_outline, size: 14, color: design.onIncome),
        Text(
          label,
          style: design.badge.copyWith(
            color: success ? design.onIncome : design.onGoal,
          ),
        ),
      ],
    ),
  );
}

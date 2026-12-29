import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';

class GoalsSummaryHeader extends StatelessWidget {
  const GoalsSummaryHeader({
    super.key,
    required this.totalGoals,
    required this.completedGoals,
    required this.overallProgressPercent,
  });

  final int totalGoals;
  final int completedGoals;
  final double overallProgressPercent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final progress = (overallProgressPercent / 100).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(
                  AppIcons.trophy,
                  color: colors.onWarningSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumo das metas',
                      style: textTheme.titleLarge?.copyWith(
                        color: colors.textPrimary,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      '$completedGoals de $totalGoals concluidas',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${overallProgressPercent.toStringAsFixed(0)}%',
                style: textTheme.headlineMedium?.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: AppRadius.xsAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: colors.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(colors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

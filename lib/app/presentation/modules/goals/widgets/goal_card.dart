import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/goal_entity.dart';

class GoalCard extends StatelessWidget {
  GoalCard({super.key, required this.goal, required this.onTap});

  final GoalEntity goal;
  final VoidCallback onTap;
  final NumberFormat _currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final (statusColor, statusSoft, statusOnSoft) = _statusColors(colors);

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AppIcon(
                    AppIcons.chevronRight,
                    color: colors.textTertiary,
                  ),
                ],
              ),
              if ((goal.description ?? '').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  goal.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _StatusPill(
                    label: goal.status.label,
                    backgroundColor: statusSoft,
                    foregroundColor: statusOnSoft,
                  ),
                  const Spacer(),
                  Text(
                    '${goal.cappedProgressPercent.toStringAsFixed(0)}%',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: AppRadius.xsAll,
                child: LinearProgressIndicator(
                  value: goal.cappedProgressRatio,
                  minHeight: 7,
                  backgroundColor: colors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${_currency.format(goal.currentAmount)} de ${_currency.format(goal.targetAmount)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: colors.textSecondary,
                  fontSize: 13,
                ),
              ),
              if (goal.targetDate != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.eventAvailable,
                      color: colors.textTertiary,
                      size: AppIconSize.sm,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Data limite: ${_dateFormat.format(goal.targetDate!)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  (Color, Color, Color) _statusColors(AppColorTokens colors) {
    if (goal.isCompleted) {
      return (colors.positive, colors.positiveSoft, colors.onPositiveSoft);
    }
    if (goal.isArchived) {
      return (colors.textTertiary, colors.surfaceMuted, colors.textSecondary);
    }
    return (colors.warning, colors.warningSoft, colors.onWarningSoft);
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: context.appTextTheme.labelMedium?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

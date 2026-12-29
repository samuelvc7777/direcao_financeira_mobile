import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/goal_entity.dart';
import 'goal_card.dart';
import 'goals_summary_header.dart';

class GoalsContent extends StatelessWidget {
  const GoalsContent({
    super.key,
    required this.activeGoals,
    required this.completedGoals,
    required this.archivedGoals,
    required this.overallProgressPercent,
    required this.onCreate,
    required this.onEdit,
    required this.onComplete,
    required this.onArchive,
  });

  final List<GoalEntity> activeGoals;
  final List<GoalEntity> completedGoals;
  final List<GoalEntity> archivedGoals;
  final double overallProgressPercent;
  final VoidCallback onCreate;
  final ValueChanged<GoalEntity> onEdit;
  final ValueChanged<GoalEntity> onComplete;
  final ValueChanged<GoalEntity> onArchive;

  @override
  Widget build(BuildContext context) {
    final totalVisible = activeGoals.length + completedGoals.length;
    return RefreshIndicator(
      onRefresh: () async {},
      notificationPredicate: (_) => false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              96,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GoalsSummaryHeader(
                        totalGoals: totalVisible,
                        completedGoals: completedGoals.length,
                        overallProgressPercent: overallProgressPercent,
                      ),
                      const SizedBox(height: 18),
                      _GoalSection(
                        title: 'Ativas',
                        goals: activeGoals,
                        onTap: (goal) => _showGoalActions(context, goal),
                      ),
                      if (completedGoals.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _GoalSection(
                          title: 'Concluidas',
                          goals: completedGoals,
                          onTap: (goal) => _showGoalActions(context, goal),
                        ),
                      ],
                      if (archivedGoals.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _GoalSection(
                          title: 'Arquivadas',
                          goals: archivedGoals,
                          onTap: (goal) => _showGoalActions(context, goal),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showGoalActions(BuildContext context, GoalEntity goal) async {
    final colors = context.colors;
    final action = await showModalBottomSheet<_GoalAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.transparent,
      barrierColor: colors.scrim,
      builder: (context) => _GoalActionsSheet(goal: goal),
    );

    if (action == _GoalAction.edit) {
      onEdit(goal);
      return;
    }

    if (action == _GoalAction.complete) {
      onComplete(goal);
      return;
    }

    if (action == _GoalAction.archive) {
      onArchive(goal);
    }
  }
}

class _GoalSection extends StatelessWidget {
  const _GoalSection({
    required this.title,
    required this.goals,
    required this.onTap,
  });

  final String title;
  final List<GoalEntity> goals;
  final ValueChanged<GoalEntity> onTap;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.appTextTheme.titleSmall?.copyWith(
            color: colors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...goals.map(
          (goal) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GoalCard(goal: goal, onTap: () => onTap(goal)),
          ),
        ),
      ],
    );
  }
}

enum _GoalAction { edit, complete, archive }

class _GoalActionsSheet extends StatelessWidget {
  _GoalActionsSheet({required this.goal});

  final GoalEntity goal;
  final NumberFormat _currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'pt_BR');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final (statusSoft, statusOnSoft) = _statusColors(colors, goal);

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          padding: const EdgeInsets.fromLTRB(18, AppSpacing.md, 18, 22),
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
                      color: statusSoft,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: AppIcon(AppIcons.flag, color: statusOnSoft),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _subtitle(),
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
              _GoalActionTile(
                icon: AppIcons.edit,
                title: 'Editar meta',
                subtitle: 'Alterar valores, prazo ou descricao',
                accentColor: colors.warning,
                softColor: colors.warningSoft,
                onSoftColor: colors.onWarningSoft,
                onTap: () => Navigator.of(context).pop(_GoalAction.edit),
              ),
              if (!goal.isCompleted && !goal.isArchived) ...[
                const SizedBox(height: 10),
                _GoalActionTile(
                  icon: AppIcons.checkCircle,
                  title: 'Concluir meta',
                  subtitle: 'Marcar esta meta como finalizada',
                  accentColor: colors.positive,
                  softColor: colors.positiveSoft,
                  onSoftColor: colors.onPositiveSoft,
                  onTap: () => Navigator.of(context).pop(_GoalAction.complete),
                ),
              ],
              if (!goal.isArchived) ...[
                const SizedBox(height: 10),
                _GoalActionTile(
                  icon: AppIcons.archive,
                  title: 'Arquivar meta',
                  subtitle: 'Remover da lista principal',
                  accentColor: colors.negative,
                  softColor: colors.negativeSoft,
                  onSoftColor: colors.onNegativeSoft,
                  onTap: () => Navigator.of(context).pop(_GoalAction.archive),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle() {
    final value =
        '${_currency.format(goal.currentAmount)} de ${_currency.format(goal.targetAmount)}';
    if (goal.targetDate == null) {
      return value;
    }

    return '$value - limite ${_dateFormat.format(goal.targetDate!)}';
  }

  (Color, Color) _statusColors(AppColorTokens colors, GoalEntity goal) {
    if (goal.isCompleted) return (colors.positiveSoft, colors.onPositiveSoft);
    if (goal.isArchived) return (colors.surfaceMuted, colors.textSecondary);
    return (colors.warningSoft, colors.onWarningSoft);
  }
}

class _GoalActionTile extends StatelessWidget {
  const _GoalActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.softColor,
    required this.onSoftColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color softColor;
  final Color onSoftColor;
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
            border: Border.all(color: accentColor.withValues(alpha: 0.24)),
          ),
          child: Row(
            children: [
              AppIcon(icon, color: onSoftColor),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        color: onSoftColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.chevronRight, color: onSoftColor),
            ],
          ),
        ),
      ),
    );
  }
}

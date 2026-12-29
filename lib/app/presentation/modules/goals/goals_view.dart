import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../widgets/app_loading_indicator.dart';
import 'goals_controller.dart';
import 'widgets/goal_form_sheet.dart';
import 'widgets/goals_content.dart';
import 'widgets/goals_empty_state.dart';
import 'widgets/goals_error_state.dart';

class GoalsView extends GetView<GoalsController> {
  const GoalsView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Minhas Metas'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: () => controller.loadGoals(),
            icon: AppIcon(AppIcons.refresh, color: colors.textPrimary),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        backgroundColor: colors.warning,
        foregroundColor: colors.onWarning,
        elevation: 0,
        child: AppIcon(AppIcons.add, color: colors.onWarning),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return AppLoadingScreen(
            label: 'Carregando metas',
            accentColor: colors.warning,
          );
        }

        final error = controller.errorMessage.value;
        if (error != null) {
          return GoalsErrorState(
            message: error,
            onRetry: () => controller.loadGoals(),
          );
        }

        if (controller.visibleGoals.isEmpty) {
          return GoalsEmptyState(onCreate: () => _openForm(context));
        }

        return GoalsContent(
          activeGoals: controller.activeGoals,
          completedGoals: controller.completedGoals,
          archivedGoals: controller.archivedGoals,
          overallProgressPercent: controller.overallProgressPercent,
          onCreate: () => _openForm(context),
          onEdit: (goal) => _openForm(context, goal: goal),
          onComplete: controller.completeGoal,
          onArchive: controller.confirmArchiveGoal,
        );
      }),
    );
  }

  void _openForm(BuildContext context, {dynamic goal}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.transparent,
      barrierColor: context.colors.scrim,
      builder: (_) => GoalFormSheet(goal: goal),
    );
  }
}

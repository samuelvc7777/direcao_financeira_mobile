import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';

class GoalsEmptyState extends StatelessWidget {
  const GoalsEmptyState({super.key, required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.warningSoft,
                  borderRadius: AppRadius.lgAll,
                ),
                child: AppIcon(
                  AppIcons.flag,
                  color: colors.onWarningSoft,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Nenhuma meta cadastrada',
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Crie uma meta para acompanhar progresso financeiro sem misturar com o objetivo mensal da tela de custos.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const AppIcon(AppIcons.add),
                label: const Text('Criar meta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

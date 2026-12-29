import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../register_controller.dart';

class PasswordRequirementsPanel extends GetView<RegisterController> {
  const PasswordRequirementsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Requisitos da senha', style: textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm + 2),
          Obx(
            () => Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              children: [
                _RequirementChip(
                  label: '8 caracteres',
                  isMet: controller.hasMinLength.value,
                ),
                _RequirementChip(
                  label: '1 maiúscula',
                  isMet: controller.hasUppercase.value,
                ),
                _RequirementChip(
                  label: '1 minúscula',
                  isMet: controller.hasLowercase.value,
                ),
                _RequirementChip(
                  label: '1 símbolo',
                  isMet: controller.hasSpecial.value,
                ),
                _RequirementChip(
                  label: 'senhas idênticas',
                  isMet: controller.passwordsMatch.value,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.isMet});

  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isMet ? colors.positiveSoft : colors.surfaceMuted,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            isMet ? AppIcons.checkCircle : AppIcons.radioUnchecked,
            size: AppIconSize.xs,
            color: isMet ? colors.onPositiveSoft : colors.textTertiary,
            filled: isMet,
          ),
          const SizedBox(width: AppSpacing.xs + 1),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: isMet ? colors.onPositiveSoft : colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

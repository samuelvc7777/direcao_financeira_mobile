import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_filled_button.dart';
import '../../widgets/custom_text_field.dart';
import 'reset_password_controller.dart';

class ResetPasswordView extends GetView<ResetPasswordController> {
  const ResetPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Scaffold(
      backgroundColor: colors.background,
      body: PageContent(
        maxWidth: 460,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.huge,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.huge),
                AppIcon(
                  AppIcons.lockReset,
                  size: 56,
                  color: colors.textPrimary,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Crie uma nova senha',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Digite uma senha segura para recuperar o acesso ao app.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                Obx(
                  () => CustomTextField(
                    controller: controller.passwordController,
                    label: 'Nova senha',
                    hint: 'Minimo 8 caracteres',
                    icon: AppIcons.lock,
                    isPassword: true,
                    obscureText: !controller.isPasswordVisible.value,
                    onTogglePassword: controller.togglePasswordVisibility,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Obx(
                  () => CustomTextField(
                    controller: controller.confirmPasswordController,
                    label: 'Confirmar senha',
                    hint: 'Digite a mesma senha',
                    icon: AppIcons.lockReset,
                    isPassword: true,
                    obscureText: !controller.isConfirmPasswordVisible.value,
                    onTogglePassword:
                        controller.toggleConfirmPasswordVisibility,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl + AppSpacing.xs),
                Obx(
                  () => CustomFilledButton(
                    text: 'SALVAR NOVA SENHA',
                    isLoading: controller.isLoading.value,
                    onPressed: controller.updatePassword,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

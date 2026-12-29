import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../routes/app_pages.dart';
import '../../widgets/auth_primary_button.dart';
import '../../widgets/auth_text_field.dart';
import 'login_controller.dart';
import 'widgets/login_header.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.md,
                AppSpacing.xxl,
                AppSpacing.xxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 390),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 257, child: LoginHeader()),
                      const SizedBox(height: AppSpacing.xxl + AppSpacing.xs),
                      AuthTextField(
                        controller: controller.emailController,
                        label: 'E-mail',
                        hint: 'seu@email.com',
                        icon: AppIcons.mail,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md + 2),
                      Obx(
                        () => AuthTextField(
                          controller: controller.passwordController,
                          label: 'Senha',
                          hint: '••••••••',
                          icon: AppIcons.lock,
                          obscureText: !controller.isPasswordVisible.value,
                          onTogglePassword: controller.togglePasswordVisibility,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: controller.openPasswordRecovery,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Esqueceu a senha?',
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.accentInfo,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Obx(
                        () => AuthPrimaryButton(
                          label: 'ENTRAR',
                          isLoading: controller.isLoading.value,
                          onPressed: () => _submit(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      TextButton(
                        onPressed: () => Get.toNamed(AppRoutes.register),
                        child: Text(
                          'Ainda não tem conta? Cadastre-se',
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    await controller.login();
  }
}

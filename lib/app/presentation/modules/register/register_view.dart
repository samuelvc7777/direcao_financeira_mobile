import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../formatters/br_text_input_formatters.dart';
import '../../widgets/auth_primary_button.dart';
import '../../widgets/auth_sensitive_data_consent_sheet.dart';
import '../../widgets/auth_text_field.dart';
import 'register_controller.dart';
import 'widgets/password_requirements_panel.dart';
import 'widgets/register_header.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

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
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              0,
              AppSpacing.xxl,
              AppSpacing.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 247, child: RegisterHeader()),
                    const SizedBox(height: AppSpacing.xl + 2),
                    AuthTextField(
                      controller: controller.nameController,
                      label: 'Nome completo',
                      hint: 'Seu nome',
                      icon: AppIcons.person,
                      height: 60,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AuthTextField(
                      controller: controller.emailController,
                      label: 'E-mail',
                      hint: 'seu@email.com',
                      icon: AppIcons.mail,
                      height: 60,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AuthTextField(
                      controller: controller.phoneController,
                      label: 'Telefone',
                      hint: '(11) 99999-9999',
                      icon: AppIcons.phone,
                      height: 60,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        DigitsMaskTextInputFormatter('(##) #####-####'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Obx(
                      () => controller.showReferralCodeInput.value
                          ? Column(
                              children: [
                                AuthTextField(
                                  controller: controller.referralCodeController,
                                  label: 'Codigo de indicacao',
                                  hint: 'Opcional',
                                  icon: AppIcons.cardGiftcard,
                                  height: 60,
                                  keyboardType: TextInputType.text,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  textInputAction: TextInputAction.next,
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                    Obx(
                      () => AuthTextField(
                        controller: controller.passwordController,
                        label: 'Senha',
                        hint: 'Mínimo 8 caracteres',
                        icon: AppIcons.lock,
                        height: 60,
                        obscureText: !controller.isPasswordVisible.value,
                        onTogglePassword: controller.togglePasswordVisibility,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Obx(
                      () => AuthTextField(
                        controller: controller.confirmPasswordController,
                        label: 'Confirme sua senha',
                        hint: 'Digite a mesma senha',
                        icon: AppIcons.sync,
                        height: 60,
                        obscureText: !controller.isConfirmPasswordVisible.value,
                        onTogglePassword:
                            controller.toggleConfirmPasswordVisibility,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl + 2),
                    const PasswordRequirementsPanel(),
                    const SizedBox(height: AppSpacing.xl + 2),
                    Obx(
                      () => AuthPrimaryButton(
                        label: 'CADASTRAR AGORA',
                        isLoading: controller.isLoading.value,
                        onPressed: () => _submit(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    TextButton(
                      onPressed: Get.back,
                      child: Text(
                        'Já possui uma conta? Faça Login',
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
    );
  }

  Future<void> _submit(BuildContext context) async {
    if (!controller.acceptedSensitiveDataConsent.value) {
      final accepted = await showAuthSensitiveDataConsentSheet(context);
      if (!accepted) return;
      controller.setSensitiveDataConsentAccepted(true);
    }
    await controller.register();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/feedback/app_snackbar.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../../domain/usecases/category_use_cases.dart';
import '../../../domain/usecases/register_use_case.dart';
import '../../../domain/usecases/referral_settings_use_cases.dart';
import '../../../routes/app_pages.dart';

class RegisterController extends GetxController {
  RegisterController({
    required this.registerUseCase,
    required this.ensureDefaultCategoriesUseCase,
    this.getReferralSettingsUseCase,
    this.onboardingRepository,
  });

  final RegisterUseCase registerUseCase;
  final EnsureDefaultCategoriesUseCase ensureDefaultCategoriesUseCase;
  final GetReferralSettingsUseCase? getReferralSettingsUseCase;
  final IOnboardingRepository? onboardingRepository;
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final referralCodeController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final isLoading = false.obs;
  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;
  final acceptedSensitiveDataConsent = false.obs;
  final showReferralCodeInput = true.obs;

  final hasMinLength = false.obs;
  final hasUppercase = false.obs;
  final hasLowercase = false.obs;
  final hasSpecial = false.obs;
  final passwordsMatch = false.obs;

  @override
  void onInit() {
    super.onInit();
    passwordController.addListener(_validatePassword);
    confirmPasswordController.addListener(_validatePassword);
    _loadReferralSettings();
  }

  Future<void> _loadReferralSettings() async {
    final useCase = getReferralSettingsUseCase;
    if (useCase == null) return;

    final result = await useCase();
    result.fold((_) => showReferralCodeInput.value = true, (settings) {
      showReferralCodeInput.value = settings.canShowRegisterInput;
      if (!settings.canShowRegisterInput) {
        referralCodeController.clear();
      }
    });
  }

  void _validatePassword() {
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    hasMinLength.value = password.length >= 8;
    hasUppercase.value = password.contains(RegExp(r'[A-Z]'));
    hasLowercase.value = password.contains(RegExp(r'[a-z]'));
    hasSpecial.value = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
    passwordsMatch.value = password.isNotEmpty && password == confirmPassword;
  }

  void togglePasswordVisibility() => isPasswordVisible.toggle();
  void toggleConfirmPasswordVisibility() => isConfirmPasswordVisible.toggle();

  void setSensitiveDataConsentAccepted(bool value) {
    acceptedSensitiveDataConsent.value = value;
  }

  Future<void> register() async {
    if (!acceptedSensitiveDataConsent.value) {
      _showError(
        'Consentimento obrigatorio',
        'Leia e aceite o uso de dados e permissoes sensiveis para continuar.',
      );
      return;
    }

    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final referralCode = showReferralCodeInput.value
        ? referralCodeController.text.trim()
        : '';
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showError('Erro', 'Por favor, preencha todos os campos.');
      return;
    }

    if (!passwordsMatch.value) {
      _showError('Erro', 'As senhas nao coincidem.');
      return;
    }

    isLoading.value = true;
    final result = await registerUseCase.execute(
      name,
      email,
      password,
      phone,
      referralCode: referralCode.isEmpty ? null : referralCode,
    );

    await result.fold(
      (failure) async {
        _showError('Erro no Cadastro', failure.message);
      },
      (user) async {
        final onboardingRepo = onboardingRepository;
        if (onboardingRepo != null && user.id > 0) {
          final onboardingResult = await onboardingRepo.saveProgress(
            OnboardingProgressEntity.initialForNewUser(user.id),
          );
          onboardingResult.fold(
            (failure) => debugPrint(
              '[RegisterController] Nao foi possivel salvar onboarding inicial: ${failure.message}',
            ),
            (_) {},
          );
        }

        final categoriesResult = await ensureDefaultCategoriesUseCase();
        categoriesResult.fold(
          (failure) {
            Get.offAllNamed(AppRoutes.onboarding);
            _showError(
              'Cadastro realizado',
              'Sua conta foi criada, mas nao foi possivel criar as categorias padrao: ${failure.message}',
            );
          },
          (_) {
            Get.offAllNamed(AppRoutes.onboarding);
          },
        );
      },
    );
    isLoading.value = false;
  }

  void _showError(String title, String message) {
    AppSnackbar.error(title, message);
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    referralCodeController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}

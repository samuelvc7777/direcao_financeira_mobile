import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_app_bar.dart';
import 'costs_gains_wizard_controller.dart';
import 'costs_gains_wizard_presentation.dart';
import 'widgets/costs_gains_wizard_step_content.dart';

class CostsGainsWizardView extends GetView<CostsGainsWizardController> {
  const CostsGainsWizardView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(title: 'Configuracoes', showBackButton: true),
      bottomNavigationBar: PageContent(
        maxWidth: 800,
        child: Obx(
          () => _WizardBottomBar(
            isFirstStep: controller.isFirstStep,
            isLastStep: controller.isLastStep,
            isSubmitting: controller.isSubmitting.value,
            accentColor: wizardStepAccent(controller.activeStep, colors),
            onBack: controller.goBack,
            onContinue: controller.continueOrFinish,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
          final activeStep = controller.activeStep;
          final presentation = wizardStepPresentation(activeStep);
          final accentColor = wizardStepAccent(activeStep, colors);

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final horizontalPadding = width < 360
                  ? 10.0
                  : width < 430
                  ? 14.0
                  : 18.0;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  4,
                  horizontalPadding,
                  98,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _WizardHero(
                          presentation: presentation,
                          accentColor: accentColor,
                          stepIndex: controller.currentStep.value + 1,
                          totalSteps: controller.steps.length,
                          progressPercent: controller.progressPercent,
                          progress: controller.progress,
                        ),
                        const SizedBox(height: 10),
                        CostsGainsWizardStepContent(
                          controller: controller,
                          step: activeStep,
                          presentation: presentation,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

class _WizardHero extends StatelessWidget {
  const _WizardHero({
    required this.presentation,
    required this.accentColor,
    required this.stepIndex,
    required this.totalSteps,
    required this.progressPercent,
    required this.progress,
  });

  final CostsGainsWizardStepPresentation presentation;
  final Color accentColor;
  final int stepIndex;
  final int totalSteps;
  final int progressPercent;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: AppRadius.lgAll,
            ),
            child: AppIcon(
              presentation.icon,
              color: colors.contrastOn(accentColor),
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            presentation.title,
            style: textTheme.titleLarge?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            presentation.subtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Etapa $stepIndex de $totalSteps',
                style: textTheme.bodyMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '$progressPercent%',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: colors.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              totalSteps,
              (index) => AnimatedContainer(
                duration: AppMotion.normal,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: index == stepIndex - 1 ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.pillAll,
                  color: index <= stepIndex - 1
                      ? accentColor
                      : colors.surfaceSelected,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WizardBottomBar extends StatelessWidget {
  const _WizardBottomBar({
    required this.isFirstStep,
    required this.isLastStep,
    required this.isSubmitting,
    required this.accentColor,
    required this.onBack,
    required this.onContinue,
  });

  final bool isFirstStep;
  final bool isLastStep;
  final bool isSubmitting;
  final Color accentColor;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onAccent = colors.contrastOn(accentColor);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.borderSubtle)),
        ),
        child: Row(
          children: [
            if (!isFirstStep) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSubmitting ? null : onBack,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    side: BorderSide(color: colors.borderSubtle),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                    foregroundColor: colors.textPrimary,
                  ),
                  icon: const AppIcon(AppIcons.arrowBack, size: 18),
                  label: const Text('Voltar'),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: isSubmitting ? null : onContinue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  backgroundColor: accentColor,
                  foregroundColor: onAccent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.lgAll,
                  ),
                ),
                icon: isSubmitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: onAccent,
                        ),
                      )
                    : AppIcon(
                        isLastStep
                            ? AppIcons.checkCircle
                            : AppIcons.arrowForward,
                        color: onAccent,
                      ),
                label: Text(
                  isLastStep ? 'Calcular' : 'Continuar',
                  style: context.appTextTheme.titleMedium?.copyWith(
                    color: onAccent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../widgets/custom_text_field.dart';
import '../../costs_gains_settings/costs_gains_draft.dart';
import '../costs_gains_wizard_controller.dart';
import '../costs_gains_wizard_presentation.dart';

class CostsGainsWizardStepContent extends StatelessWidget {
  const CostsGainsWizardStepContent({
    super.key,
    required this.controller,
    required this.step,
    required this.presentation,
  });

  final CostsGainsWizardController controller;
  final CostsGainsWizardStep step;
  final CostsGainsWizardStepPresentation presentation;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final accent = wizardStepAccent(step, colors);
    final soft = wizardStepSoft(step, colors);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(
                  presentation.icon,
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      presentation.cardTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      presentation.cardSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFields(context, accent),
        ],
      ),
    );
  }

  Widget _buildFields(BuildContext context, Color accent) {
    final colors = context.colors;

    switch (step) {
      case CostsGainsWizardStep.goal:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomTextField(
              controller: controller.desiredProfitController,
              label: 'Lucro desejado',
              hint: 'R\$ 4.000,00',
              icon: AppIcons.money,
              compact: true,
              keyboardType: TextInputType.number,
              inputFormatters: controller.currencyFormatters,
            ),
            const SizedBox(height: 6),
            const _SupportText(
              text: 'Valor liquido que voce quer ganhar por mes.',
            ),
          ],
        );
      case CostsGainsWizardStep.journey:
        return Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: controller.workDaysController,
                label: 'Dias/semana',
                hint: '6 dias',
                icon: AppIcons.calendarToday,
                compact: true,
                keyboardType: TextInputType.number,
                inputFormatters: controller.integerFormatters,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                controller: controller.workHoursController,
                label: 'Horas/dia',
                hint: '12,0 h',
                icon: AppIcons.schedule,
                compact: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: controller.decimalFormatters,
              ),
            ),
          ],
        );
      case CostsGainsWizardStep.mileage:
        return CustomTextField(
          controller: controller.kmPerDayController,
          label: 'KM por dia',
          hint: '150 km',
          icon: AppIcons.speed,
          compact: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: controller.decimalFormatters,
        );
      case CostsGainsWizardStep.vehicle:
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: controller.financeController,
                    label: 'Financ./Aluguel',
                    hint: 'R\$ 0,00',
                    icon: AppIcons.homeWork,
                    compact: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: controller.currencyFormatters,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CustomTextField(
                    controller: controller.insuranceController,
                    label: 'Seguro',
                    hint: 'R\$ 0,00',
                    icon: AppIcons.shield,
                    compact: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: controller.currencyFormatters,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            CustomTextField(
              controller: controller.maintenanceController,
              label: 'Manutencao mensal',
              hint: 'R\$ 0,00',
              icon: AppIcons.build,
              compact: true,
              keyboardType: TextInputType.number,
              inputFormatters: controller.currencyFormatters,
            ),
            const SizedBox(height: 8),
            CustomTextField(
              controller: controller.annualTaxesController,
              label: 'IPVA + Licenciamento (anual)',
              hint: 'R\$ 0,00',
              icon: AppIcons.receipt,
              compact: true,
              keyboardType: TextInputType.number,
              inputFormatters: controller.currencyFormatters,
            ),
            const SizedBox(height: 6),
            const _SupportText(
              text:
                  'Esse valor anual sera diluido automaticamente no calculo mensal.',
            ),
          ],
        );
      case CostsGainsWizardStep.fuel:
        return Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: controller.fuelPriceController,
                label: 'Preco/Litro',
                hint: 'R\$ 6,00',
                icon: AppIcons.money,
                compact: true,
                keyboardType: TextInputType.number,
                inputFormatters: controller.currencyFormatters,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                controller: controller.kmPerLiterController,
                label: 'Km/Litro',
                hint: '10,5 km/L',
                icon: AppIcons.speed,
                compact: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: controller.decimalFormatters,
              ),
            ),
          ],
        );
      case CostsGainsWizardStep.platform:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(
              () => Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _FeeTypeButton(
                        label: 'Percentual',
                        icon: AppIcons.percent,
                        isSelected:
                            controller.selectedPlatformFeeType.value ==
                            PlatformFeeType.percentage,
                        accent: accent,
                        onTap: () => controller.updatePlatformFeeType(
                          PlatformFeeType.percentage,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _FeeTypeButton(
                        label: 'Fixo',
                        icon: AppIcons.check,
                        isSelected:
                            controller.selectedPlatformFeeType.value ==
                            PlatformFeeType.fixed,
                        accent: accent,
                        onTap: () => controller.updatePlatformFeeType(
                          PlatformFeeType.fixed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Obx(
              () =>
                  controller.selectedPlatformFeeType.value ==
                      PlatformFeeType.fixed
                  ? CustomTextField(
                      controller: controller.platformFeeController,
                      label: 'Valor fixo mensal (opcional)',
                      hint: 'Deixe vazio se nao souber',
                      icon: AppIcons.wallet,
                      compact: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: controller.currencyFormatters,
                    )
                  : CustomTextField(
                      controller: controller.platformFeeController,
                      label: 'Percentual medio (opcional)',
                      hint: 'Deixe vazio se nao souber',
                      icon: AppIcons.percent,
                      compact: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: controller.decimalFormatters,
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 14),
                        child: AppIcon(
                          AppIcons.percent,
                          color: colors.purple,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            const _SupportText(
              text:
                  'Uber e 99 geralmente ja mostram valores com a taxa descontada. Se voce nao souber a taxa, deixe em branco.',
            ),
          ],
        );
    }
  }
}

class _FeeTypeButton extends StatelessWidget {
  const _FeeTypeButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isSelected
        ? colors.contrastOn(accent)
        : colors.textSecondary;

    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.normal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdAll,
          color: isSelected ? accent : colors.transparent,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, size: 18, color: foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: context.appTextTheme.bodyMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportText extends StatelessWidget {
  const _SupportText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.appTextTheme.bodyMedium?.copyWith(
        color: context.colors.textSecondary,
      ),
    );
  }
}

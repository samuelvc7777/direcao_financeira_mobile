import 'package:flutter/material.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_palette.dart';
import 'costs_gains_wizard_controller.dart';

class CostsGainsWizardStepPresentation {
  const CostsGainsWizardStepPresentation({
    required this.title,
    required this.subtitle,
    required this.cardTitle,
    required this.cardSubtitle,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final String cardTitle;
  final String cardSubtitle;
  final IconData icon;
  final Color accent;
}

CostsGainsWizardStepPresentation wizardStepPresentation(
  CostsGainsWizardStep step,
) {
  switch (step) {
    case CostsGainsWizardStep.goal:
      return const CostsGainsWizardStepPresentation(
        title: 'Seu Objetivo',
        subtitle: 'Quanto voce quer ganhar de lucro no mes?',
        cardTitle: 'Meta de lucro mensal',
        cardSubtitle: 'Quanto voce quer levar para casa no final do mes?',
        icon: AppIcons.trophy,
        accent: AppPalette.blueLight,
      );
    case CostsGainsWizardStep.journey:
      return const CostsGainsWizardStepPresentation(
        title: 'Jornada',
        subtitle: 'Quanto tempo voce vai trabalhar?',
        cardTitle: 'Sua jornada',
        cardSubtitle: 'Informe sua rotina de trabalho',
        icon: AppIcons.schedule,
        accent: AppPalette.tealLight,
      );
    case CostsGainsWizardStep.mileage:
      return const CostsGainsWizardStepPresentation(
        title: 'Quilometragem',
        subtitle: 'Quantos KMs voce pretende rodar?',
        cardTitle: 'Quilometragem',
        cardSubtitle: 'Quantos quilometros voce roda por dia?',
        icon: AppIcons.altRoute,
        accent: AppPalette.amberLight,
      );
    case CostsGainsWizardStep.vehicle:
      return const CostsGainsWizardStepPresentation(
        title: 'Veiculo',
        subtitle: 'Custos fixos mensais do carro',
        cardTitle: 'Custos do veiculo',
        cardSubtitle: 'Despesas fixas mensais',
        icon: AppIcons.carFilled,
        accent: AppPalette.greenLight,
      );
    case CostsGainsWizardStep.fuel:
      return const CostsGainsWizardStepPresentation(
        title: 'Combustivel',
        subtitle: 'Preco e consumo do veiculo',
        cardTitle: 'Combustivel',
        cardSubtitle: 'Preco medio e autonomia do veiculo',
        icon: AppIcons.fuel,
        accent: AppPalette.redLight,
      );
    case CostsGainsWizardStep.platform:
      return const CostsGainsWizardStepPresentation(
        title: 'Plataforma',
        subtitle: 'Taxa opcional dos apps de corrida',
        cardTitle: 'Taxa da plataforma',
        cardSubtitle: 'Preencha apenas se voce souber esse custo',
        icon: AppIcons.percent,
        accent: AppPalette.purpleLight,
      );
  }
}

Color wizardStepAccent(CostsGainsWizardStep step, AppColorTokens colors) {
  return switch (step) {
    CostsGainsWizardStep.goal => colors.accentInfo,
    CostsGainsWizardStep.journey => colors.teal,
    CostsGainsWizardStep.mileage => colors.warning,
    CostsGainsWizardStep.vehicle => colors.positive,
    CostsGainsWizardStep.fuel => colors.negative,
    CostsGainsWizardStep.platform => colors.purple,
  };
}

Color wizardStepSoft(CostsGainsWizardStep step, AppColorTokens colors) {
  return switch (step) {
    CostsGainsWizardStep.goal => colors.accentInfoSoft,
    CostsGainsWizardStep.journey => colors.tealSoft,
    CostsGainsWizardStep.mileage => colors.warningSoft,
    CostsGainsWizardStep.vehicle => colors.positiveSoft,
    CostsGainsWizardStep.fuel => colors.negativeSoft,
    CostsGainsWizardStep.platform => colors.purpleSoft,
  };
}

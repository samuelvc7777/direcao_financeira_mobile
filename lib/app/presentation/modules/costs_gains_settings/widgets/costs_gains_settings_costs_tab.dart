import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../costs_gains_settings_controller.dart';

class CostsGainsSettingsCostsTab extends StatelessWidget {
  CostsGainsSettingsCostsTab({super.key, required this.controller});

  final CostsGainsSettingsController controller;
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final kmBad = controller.perKmTarget * 0.6;
    final hourBad = controller.perHourTarget * 0.6;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _TrafficLightHeroCard(),
        const SizedBox(height: 8),
        _ThresholdCard(
          icon: AppIcons.altRoute,
          title: 'Ganho por KM',
          subtitle: 'Por km rodado',
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badValue: _currency.format(kmBad),
          goodValue: _currency.format(controller.perKmTarget),
          cardTint: colors.positive,
        ),
        const SizedBox(height: 8),
        _ThresholdCard(
          icon: AppIcons.schedule,
          title: 'Ganho por Hora',
          subtitle: 'Por hora trabalhada',
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badValue: _currency.format(hourBad),
          goodValue: _currency.format(controller.perHourTarget),
          cardTint: colors.accentInfo,
        ),
        const SizedBox(height: 8),
        _ThresholdCard(
          icon: AppIcons.person,
          title: 'Nota do Passageiro',
          subtitle: 'Nota minima ideal',
          badLabel: 'Ruim',
          goodLabel: 'Bom',
          badValue: '4.6',
          goodValue: '5.0',
          cardTint: colors.warning,
        ),
        const SizedBox(height: 8),
        _PrimaryAction(
          onPressed: controller.openTrafficLightSettings,
          icon: AppIcons.save,
          label: 'Salvar Configuracoes',
        ),
      ],
    );
  }
}

class CostsGainsSettingsDetailsSection extends StatelessWidget {
  const CostsGainsSettingsDetailsSection({
    super.key,
    required this.currency,
    required this.controller,
  });

  final NumberFormat currency;
  final CostsGainsSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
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
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.accentInfoSoft,
                      borderRadius: AppRadius.smAll,
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: AppIcon(
                      AppIcons.calculate,
                      color: colors.accentInfo,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detalhamento',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Como chegamos nesse valor',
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
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Column(
                  children: [
                    _CostRow(
                      icon: AppIcons.build,
                      iconColor: colors.textSecondary,
                      iconBackground: colors.surfaceMuted,
                      label: 'Custos fixos mensais',
                      value: currency.format(controller.fixedMonthlyCosts),
                    ),
                    const SizedBox(height: 8),
                    _CostRow(
                      icon: AppIcons.fuel,
                      iconColor: colors.warning,
                      iconBackground: colors.warningSoft,
                      label: 'Combustivel estimado',
                      value: currency.format(controller.estimatedFuel),
                    ),
                    const SizedBox(height: 8),
                    _CostRow(
                      icon: AppIcons.percent,
                      iconColor: colors.accentInfo,
                      iconBackground: colors.accentInfoSoft,
                      label: controller.platformLabel,
                      value: currency.format(controller.platformFee),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: colors.borderSubtle, height: 1),
                    const SizedBox(height: 8),
                    _CostRow(
                      icon: AppIcons.warning,
                      iconColor: colors.negative,
                      iconBackground: colors.negativeSoft,
                      label: 'TOTAL DE CUSTOS',
                      value: currency.format(controller.totalCosts),
                      highlight: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _PrimaryAction(
          onPressed: controller.applyToTrafficLight,
          icon: AppIcons.traffic,
          label: 'Aplicar no Semaforo',
        ),
        const SizedBox(height: 8),
        _SecondaryAction(controller: controller),
      ],
    );
  }
}

class _TrafficLightHeroCard extends StatelessWidget {
  const _TrafficLightHeroCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StatusDot(color: colors.negative),
              const SizedBox(width: 8),
              _StatusDot(color: colors.warning),
              const SizedBox(width: 8),
              _StatusDot(color: colors.positive),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Configurar Semaforo',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Defina seus limites para classificar corridas',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _ThresholdCard extends StatelessWidget {
  const _ThresholdCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badLabel,
    required this.goodLabel,
    required this.badValue,
    required this.goodValue,
    required this.cardTint,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badLabel;
  final String goodLabel;
  final String badValue;
  final String goodValue;
  final Color cardTint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cardTint,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(
                  icon,
                  color: colors.contrastOn(cardTint),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _Legend(color: colors.negative, label: badLabel),
              ),
              Expanded(
                child: _Legend(color: colors.positive, label: goodLabel),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _LimitBox(
                  value: badValue,
                  borderColor: colors.negative,
                  iconColor: colors.negative,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _LimitBox(
                  value: goodValue,
                  borderColor: colors.positive,
                  iconColor: colors.positive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: context.appTextTheme.bodyMedium?.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _LimitBox extends StatelessWidget {
  const _LimitBox({
    required this.value,
    required this.borderColor,
    required this.iconColor,
  });

  final String value;
  final Color borderColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Row(
        children: [
          AppIcon(AppIcons.remove, color: iconColor, size: 18),
          const Spacer(),
          Text(
            value,
            style: context.appTextTheme.titleMedium?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          AppIcon(AppIcons.add, color: iconColor, size: 18),
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: AppRadius.smAll,
          ),
          child: AppIcon(icon, color: iconColor, size: AppIconSize.sm),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: (highlight ? textTheme.titleMedium : textTheme.bodySmall)
                ?.copyWith(
                  color: highlight ? colors.textPrimary : colors.textSecondary,
                  fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
                ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyLarge?.copyWith(
              color: highlight ? colors.negative : colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          minimumSize: const Size(double.infinity, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        ),
        icon: AppIcon(icon, color: colors.onPrimary, size: AppIconSize.sm),
        label: Text(
          label,
          style: context.appTextTheme.titleMedium?.copyWith(
            color: colors.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({required this.controller});

  final CostsGainsSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return OutlinedButton.icon(
      onPressed: () => controller.openAdjustCosts(),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 42),
        side: BorderSide(color: colors.borderSubtle),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        foregroundColor: colors.textSecondary,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      icon: const AppIcon(AppIcons.edit, size: AppIconSize.sm),
      label: Text(
        'Ajustar meus custos',
        style: context.appTextTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

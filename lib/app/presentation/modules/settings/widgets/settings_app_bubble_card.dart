import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../settings_controller.dart';

class SettingsAppBubbleCard extends StatelessWidget {
  const SettingsAppBubbleCard({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BALÃO FLUTUANTE',
          style: textTheme.labelSmall?.copyWith(
            color: colors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Obx(() {
          final isEnabled = controller.isAppBubbleEnabled.value;
          final hasPermission = controller.isAppBubblePermissionGranted.value;
          final isBusy = controller.isAppBubbleBusy.value;

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: Center(
                        child: AppIcon(
                          AppIcons.bubbleChart,
                          color: colors.textPrimary,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Exibir logo sobre outros apps',
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isEnabled
                                ? 'Balão ativo fora do app. Toque nele para voltar rapidamente.'
                                : 'Mostra a logo da Direção Financeira em qualquer tela do celular.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isEnabled,
                      onChanged: isBusy ? null : controller.toggleAppBubble,
                      activeThumbColor: colors.onPrimary,
                      activeTrackColor: colors.primary,
                      inactiveThumbColor: colors.textSecondary,
                      inactiveTrackColor: colors.surfaceMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatusChip(
                      label: hasPermission
                          ? 'Permissão liberada'
                          : 'Permissão pendente',
                      backgroundColor: hasPermission
                          ? colors.positiveSoft
                          : colors.warningSoft,
                      foregroundColor: hasPermission
                          ? colors.onPositiveSoft
                          : colors.onWarningSoft,
                    ),
                    _StatusChip(
                      label: isEnabled ? 'Balão ligado' : 'Balão desligado',
                      backgroundColor: isEnabled
                          ? colors.accentInfoSoft
                          : colors.negativeSoft,
                      foregroundColor: isEnabled
                          ? colors.accentInfo
                          : colors.onNegativeSoft,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Você pode arrastar o balão pela tela e tocar nele para abrir o app.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textTertiary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                if (!hasPermission) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: isBusy
                        ? null
                        : controller.openAppBubblePermissionSettings,
                    icon: const AppIcon(
                      AppIcons.openInNew,
                      size: AppIconSize.sm,
                    ),
                    label: const Text('Liberar permissão'),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: foregroundColor.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: textTheme.labelMedium?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

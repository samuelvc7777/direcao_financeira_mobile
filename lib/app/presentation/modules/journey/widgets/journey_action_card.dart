import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../journey_controller.dart';

class JourneyActionCard extends GetView<JourneyController> {
  const JourneyActionCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isActive = controller.hasActiveShift;
      return isActive ? _buildActiveView(context) : _buildInactiveView(context);
    });
  }

  Widget _buildInactiveView(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.lgAll,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colors.textSecondary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Inativo',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: controller.startShift,
              icon: const AppIcon(AppIcons.myLocation, size: 24),
              label: Text(
                'Iniciar Turno',
                style: textTheme.titleMedium?.copyWith(
                  color: colors.onPositive,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.positive,
                foregroundColor: colors.onPositive,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.lgAll,
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: controller.activateTrafficLight,
            icon: const AppIcon(AppIcons.traffic),
            label: Text(
              'Ativar semáforo',
              style: textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              foregroundColor: colors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveView(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final panelColor = colors.positive;
    final primaryTextColor = colors.onPositive;
    final secondaryTextColor = colors.onPositive.withValues(alpha: 0.78);

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4.0),
          padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: AppRadius.lgAll,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: primaryTextColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Timer Rodando',
                    style: textTheme.titleMedium?.copyWith(
                      color: primaryTextColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Obx(
                () => Text(
                  controller.formattedElapsed,
                  style: textTheme.displayLarge?.copyWith(
                    color: primaryTextColor,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Text(
                'Tempo decorrido',
                style: textTheme.bodyLarge?.copyWith(
                  color: secondaryTextColor,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(
                    AppIcons.playCircle,
                    color: secondaryTextColor,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Início',
                        style: textTheme.bodySmall?.copyWith(
                          color: secondaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                      Obx(
                        () => Text(
                          controller.startTimeStr.value,
                          style: textTheme.titleMedium?.copyWith(
                            color: primaryTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 40),
                  AppIcon(AppIcons.route, color: secondaryTextColor, size: 24),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Km',
                        style: textTheme.bodySmall?.copyWith(
                          color: secondaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                      Obx(
                        () => Text(
                          controller.currentKm.value.toStringAsFixed(1),
                          style: textTheme.titleMedium?.copyWith(
                            color: primaryTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12.0),
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.borderSubtle, width: 1),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.positiveSoft,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.positive,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Em andamento',
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.onPositiveSoft,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      context,
                      onPressed: controller.pauseShift,
                      icon: AppIcons.pause,
                      label: 'Pausar',
                      backgroundColor: colors.warning,
                      foregroundColor: colors.onWarning,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildActionButton(
                      context,
                      onPressed: controller.finishShift,
                      icon: AppIcons.stop,
                      label: 'Parar',
                      backgroundColor: colors.negative,
                      foregroundColor: colors.onNegative,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              InkWell(
                onTap: controller.activateTrafficLight,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(AppIcons.traffic, color: colors.textPrimary),
                    const SizedBox(width: 12),
                    Text(
                      'Ativar semáforo',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    return SizedBox(
      height: 80,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          elevation: 0,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, color: foregroundColor, size: 28),
            const SizedBox(height: 4),
            Text(
              label,
              style: context.appTextTheme.titleMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

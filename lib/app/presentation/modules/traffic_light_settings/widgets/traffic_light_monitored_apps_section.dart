import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../traffic_light_settings_controller.dart';

class TrafficLightMonitoredAppsSection
    extends GetView<TrafficLightSettingsController> {
  const TrafficLightMonitoredAppsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(
      () => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(),
            const SizedBox(height: 8),
            _SelectionInfo(count: controller.selectedMonitoredAppsCount),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: controller.monitoredApps.entries
                  .map(
                    (entry) => _AppChip(
                      label: controller.displayMonitoredAppLabel(entry.key),
                      isSelected: entry.value,
                      onTap: () => controller.toggleMonitoredApp(entry.key),
                    ),
                  )
                  .toList(),
            ),
            if (controller.monitoredApps['GooglePhotos'] == true) ...[
              const SizedBox(height: 8),
              Text(
                'Abra um print de oferta em tela cheia no Google Fotos. '
                'As ofertas reconhecidas serão salvas como pendentes em Corridas.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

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
            color: colors.surfaceMuted,
            borderRadius: AppRadius.smAll,
          ),
          child: AppIcon(
            AppIcons.gridView,
            color: colors.textPrimary,
            size: AppIconSize.sm,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Apps monitorados',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Escolha os apps monitorados pelo semáforo.',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectionInfo extends StatelessWidget {
  const _SelectionInfo({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          AppIcon(
            AppIcons.checkCircle,
            color: colors.textPrimary,
            size: AppIconSize.xs,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              '$count app(s) selecionado(s)',
              style: textTheme.labelLarge?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppChip extends StatelessWidget {
  const _AppChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdAll,
          color: isSelected ? colors.primary : colors.surface,
          border: Border.all(
            color: isSelected ? colors.primary : colors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? colors.onPrimary : colors.transparent,
                border: Border.all(
                  color: isSelected ? colors.onPrimary : colors.borderSubtle,
                ),
              ),
              child: isSelected
                  ? AppIcon(AppIcons.check, size: 10, color: colors.primary)
                  : null,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: isSelected ? colors.onPrimary : colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

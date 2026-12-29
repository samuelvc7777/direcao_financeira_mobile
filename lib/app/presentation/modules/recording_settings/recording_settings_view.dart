import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/recording/recording_settings.dart';
import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/utils/responsive.dart';
import '../../widgets/custom_app_bar.dart';
import 'recording_settings_controller.dart';

class RecordingSettingsView extends GetView<RecordingSettingsController> {
  const RecordingSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(
        title: 'Configurar gravação',
        subtitle: 'Qualidade, áudio e performance',
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final horizontalPadding = width < 360
              ? 12.0
              : width < 430
              ? 16.0
              : 20.0;

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                8,
                horizontalPadding,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RecordingSummaryCard(controller: controller),
                      SizedBox(height: Responsive.vp(context, 2.4)),
                      _RecordingSection(
                        title: 'Resolução',
                        icon: AppIcons.aspectRatio,
                        child: Obx(
                          () => _OptionWrap(
                            items: RecordingResolution.values
                                .map(
                                  (option) => _SelectChip(
                                    label: option.label,
                                    selected:
                                        controller.selectedResolution.value ==
                                        option,
                                    onTap: () =>
                                        controller.setResolution(option),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      SizedBox(height: Responsive.vp(context, 2.2)),
                      _RecordingSection(
                        title: 'FPS',
                        icon: AppIcons.motionPhotos,
                        child: Obx(
                          () => _OptionWrap(
                            items: const [24, 30, 60]
                                .map(
                                  (fps) => _SelectChip(
                                    label: '$fps fps',
                                    selected:
                                        controller.selectedFps.value == fps,
                                    onTap: () => controller.setFps(fps),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      SizedBox(height: Responsive.vp(context, 2.2)),
                      Obx(
                        () => _ToggleCard(
                          title: 'Áudio',
                          subtitle: controller.isAudioEnabled.value
                              ? 'O microfone será incluído na próxima gravação.'
                              : 'A gravação ficará apenas em vídeo.',
                          icon: controller.isAudioEnabled.value
                              ? AppIcons.mic
                              : AppIcons.micOff,
                          value: controller.isAudioEnabled.value,
                          onChanged: controller.toggleAudio,
                        ),
                      ),
                      SizedBox(height: Responsive.vp(context, 2.2)),
                      _RecordingSection(
                        title: 'Câmera',
                        icon: AppIcons.cameraSwitch,
                        child: Obx(
                          () => _OptionWrap(
                            items: RecordingCameraFacing.values
                                .map(
                                  (option) => _SelectChip(
                                    label: option.label,
                                    selected:
                                        controller.selectedCameraFacing.value ==
                                        option,
                                    onTap: () =>
                                        controller.setCameraFacing(option),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      SizedBox(height: Responsive.vp(context, 2.2)),
                      _RecordingSection(
                        title: 'Compressão',
                        icon: AppIcons.highQuality,
                        child: Obx(
                          () => _OptionWrap(
                            items: RecordingCompressionProfile.values
                                .map(
                                  (option) => _SelectChip(
                                    label: option.label,
                                    selected:
                                        controller
                                            .selectedCompressionProfile
                                            .value ==
                                        option,
                                    onTap: () => controller
                                        .setCompressionProfile(option),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      SizedBox(height: Responsive.vp(context, 2.2)),
                      const _AdviceCard(
                        title: 'O que vale mais a pena ajustar',
                        message:
                            'Se quiser economizar espaço e bateria, mantenha 720p, 30 fps, áudio ligado só quando precisar e compressão equilibrada. Para melhor nitidez, use 1080p com compressão alta.',
                      ),
                      SizedBox(height: Responsive.vp(context, 3)),
                      Obx(
                        () => SizedBox(
                          width: double.infinity,
                          height: Responsive.vp(context, 7).clamp(48.0, 60.0),
                          child: ElevatedButton.icon(
                            onPressed: controller.isLoading.value
                                ? null
                                : controller.saveSettings,
                            icon: controller.isLoading.value
                                ? SizedBox(
                                    width: Responsive.sp(context, 18),
                                    height: Responsive.sp(context, 18),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colors.onPrimary,
                                    ),
                                  )
                                : AppIcon(
                                    AppIcons.save,
                                    color: colors.onPrimary,
                                    size: Responsive.sp(context, 20),
                                  ),
                            label: Text(
                              controller.isLoading.value
                                  ? 'Salvando...'
                                  : 'Salvar configurações',
                              style: textTheme.titleMedium?.copyWith(
                                color: colors.onPrimary,
                                fontSize: Responsive.sp(context, 16),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              disabledBackgroundColor: colors.surfaceMuted,
                              disabledForegroundColor: colors.textTertiary,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.lgAll,
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecordingSummaryCard extends StatelessWidget {
  const _RecordingSummaryCard({required this.controller});

  final RecordingSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(
      () => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: colors.inverseSurface,
                borderRadius: AppRadius.lgAll,
              ),
              child: AppIcon(
                AppIcons.videocam,
                color: colors.onInverseSurface,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Perfil atual',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.summaryText,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'As alterações valem na próxima gravação.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordingSection extends StatelessWidget {
  const _RecordingSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(
              icon,
              color: colors.textSecondary,
              size: Responsive.sp(context, 20),
            ),
            SizedBox(width: Responsive.sp(context, 8)),
            Text(
              title.toUpperCase(),
              style: textTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
                fontSize: Responsive.sp(context, 13),
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        SizedBox(height: Responsive.vp(context, 1.2)),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.lgAll,
            ),
            child: AppIcon(icon, color: colors.textPrimary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: colors.onPrimary,
            activeTrackColor: colors.primary,
            inactiveThumbColor: colors.textSecondary,
            inactiveTrackColor: colors.surfaceMuted,
          ),
        ],
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.accentInfoSoft,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.accentInfo.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            AppIcons.info,
            color: colors.accentInfo,
            size: Responsive.sp(context, 22),
          ),
          SizedBox(width: Responsive.sp(context, 12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionWrap extends StatelessWidget {
  const _OptionWrap({required this.items});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 12, runSpacing: 12, children: items);
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: selected ? colors.primary : colors.borderSubtle,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: selected ? colors.onPrimary : colors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

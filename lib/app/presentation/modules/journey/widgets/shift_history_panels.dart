import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../routes/app_pages.dart';
import '../../../widgets/app_loading_indicator.dart';
import '../../../widgets/premium_access_guard.dart';
import '../journey_controller.dart';
import 'journey_tour_targets.dart';
import 'manual_shift_form_sheet.dart';

class ShiftStartPanel extends StatelessWidget {
  const ShiftStartPanel({super.key, required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final tourTargets = JourneyTourScope.maybeOf(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(Responsive.sp(context, 12).clamp(10.0, 14.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          SizedBox(
            key: tourTargets?.startShiftButton,
            width: double.infinity,
            height: Responsive.vp(context, 6.0).clamp(48.0, 56.0),
            child: Obx(
              () => ElevatedButton.icon(
                onPressed: controller.canStartShift
                    ? () => PremiumAccessGuard().run(controller.startShift)
                    : null,
                icon: controller.isStartingShift.value
                    ? AppLoadingIndicator(
                        size: AppLoadingSize.compact,
                        accentColor: colors.onPositive,
                        onDark: !colors.isDark,
                      )
                    : AppIcon(
                        AppIcons.play,
                        color: colors.onPositive,
                        size: Responsive.sp(context, 24).clamp(20.0, 28.0),
                      ),
                label: Text(
                  'INICIAR TURNO',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.onPositive,
                    fontWeight: FontWeight.bold,
                    fontSize: Responsive.sp(context, 15).clamp(13.0, 17.0),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.positive,
                  foregroundColor: colors.onPositive,
                  disabledBackgroundColor: colors.positive.withValues(
                    alpha: 0.45,
                  ),
                  disabledForegroundColor: colors.onPositive.withValues(
                    alpha: 0.7,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll,
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ),
          SizedBox(height: Responsive.vp(context, 1.0).clamp(6.0, 10.0)),
          SizedBox(
            key: tourTargets?.manualShiftButton,
            width: double.infinity,
            height: Responsive.vp(context, 6.0).clamp(48.0, 56.0),
            child: Obx(
              () => ElevatedButton.icon(
                onPressed: controller.canAddManualShift
                    ? () => PremiumAccessGuard().run(() async {
                        if (!context.mounted) {
                          return;
                        }
                        ManualShiftFormSheet.show(
                          context,
                          controller: controller,
                        );
                      })
                    : null,
                icon: controller.isAddingManualShift.value
                    ? AppLoadingIndicator(
                        size: AppLoadingSize.compact,
                        accentColor: colors.onPrimary,
                        onDark: !colors.isDark,
                      )
                    : AppIcon(
                        AppIcons.addCircle,
                        color: colors.onPrimary,
                        size: Responsive.sp(context, 22).clamp(18.0, 26.0),
                      ),
                label: Text(
                  'ADICIONAR TURNO',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: Responsive.sp(context, 15).clamp(13.0, 17.0),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  disabledBackgroundColor: colors.primary.withValues(
                    alpha: 0.45,
                  ),
                  disabledForegroundColor: colors.onPrimary.withValues(
                    alpha: 0.7,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll,
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ),
          SizedBox(height: Responsive.vp(context, 1.0).clamp(6.0, 10.0)),
          _ShiftQuickControlsPanel(controller: controller),
        ],
      ),
    );
  }
}

class ShiftActivePanel extends StatelessWidget {
  const ShiftActivePanel({super.key, required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final tourTargets = JourneyTourScope.maybeOf(context);
    return Column(
      children: [
        Obx(
          () => ShiftControls(
            key: tourTargets?.activeShiftPanel,
            elapsed: controller.formattedElapsed,
            km: controller.currentKm.value,
            paused: controller.isShiftPaused,
            startTime: controller.startTimeStr.value,
            pausing: controller.isPauseShiftLoading.value,
            finishing: controller.isFinishingShift.value,
            onPause: controller.canPauseOrResumeShift
                ? () => PremiumAccessGuard().run(controller.pauseShift)
                : null,
            onFinish: controller.canFinishShift
                ? () => PremiumAccessGuard().run(controller.finishShift)
                : null,
          ),
        ),
        SizedBox(height: Responsive.vp(context, 1.2).clamp(8.0, 14.0)),
        _ShiftQuickControlsPanel(controller: controller),
      ],
    );
  }
}

class ShiftControls extends StatelessWidget {
  const ShiftControls({
    super.key,
    required this.elapsed,
    required this.km,
    required this.paused,
    required this.startTime,
    required this.onPause,
    required this.onFinish,
    this.pausing = false,
    this.finishing = false,
  });
  final String elapsed, startTime;
  final double km;
  final bool paused, pausing, finishing;
  final VoidCallback? onPause, onFinish;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            vertical: Responsive.vp(context, 2.0).clamp(12.0, 20.0),
            horizontal: Responsive.hp(context, 4.0).clamp(12.0, 20.0),
          ),
          decoration: BoxDecoration(
            color: colors.positive,
            borderRadius: AppRadius.lgAll,
          ),
          child: Column(
            children: [
              Text(
                elapsed,
                style: textTheme.displayLarge?.copyWith(
                  color: colors.onPositive,
                  fontSize: Responsive.sp(context, 32).clamp(28.0, 36.0),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: Responsive.vp(context, 0.6).clamp(4.0, 8.0)),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Responsive.hp(context, 2.5).clamp(8.0, 14.0),
                runSpacing: Responsive.vp(context, 0.6).clamp(4.0, 8.0),
                children: [
                  _ShiftMetricChip(
                    icon: paused ? AppIcons.pauseCircle : AppIcons.playCircle,
                    label: startTime,
                  ),
                  _ShiftMetricChip(
                    icon: AppIcons.route,
                    label: '${km.toStringAsFixed(1)} Km',
                  ),
                ],
              ),
              SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
              AnimatedOpacity(
                opacity: paused ? 1 : 0.75,
                duration: AppMotion.fast,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.hp(context, 2.5).clamp(8.0, 12.0),
                    vertical: Responsive.vp(context, 0.5).clamp(4.0, 6.0),
                  ),
                  decoration: BoxDecoration(
                    color: colors.onPositive.withValues(
                      alpha: paused ? 0.18 : 0.10,
                    ),
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    paused ? 'Turno pausado' : 'Turno em andamento',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onPositive,
                      fontWeight: FontWeight.w700,
                      fontSize: Responsive.sp(context, 11).clamp(10.0, 12.0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: Responsive.vp(context, 1.2).clamp(8.0, 14.0)),
        Row(
          children: [
            Expanded(
              child: ShiftActionButton(
                onPressed: onPause,
                icon: pausing
                    ? AppIcons.hourglassTop
                    : paused
                    ? AppIcons.play
                    : AppIcons.pauseCircle,
                label: paused ? 'Retomar' : 'Pausar',
                color: colors.warning,
                foregroundColor: colors.onWarning,
              ),
            ),
            SizedBox(width: Responsive.hp(context, 2.5).clamp(8.0, 14.0)),
            Expanded(
              child: ShiftActionButton(
                onPressed: onFinish,
                icon: finishing ? AppIcons.hourglassTop : AppIcons.stop,
                label: 'Parar',
                color: colors.negative,
                foregroundColor: colors.onNegative,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ShiftActionButton extends StatelessWidget {
  const ShiftActionButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.color,
    this.foregroundColor,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final Color color;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final fg = foregroundColor ?? context.colors.contrastOn(color);

    return SizedBox(
      width: double.infinity,
      height: Responsive.vp(context, 6.2).clamp(46.0, 54.0),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: AppIcon(
          icon,
          color: fg,
          size: Responsive.sp(context, 18).clamp(16.0, 20.0),
        ),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: context.appTextTheme.labelLarge?.copyWith(
            color: fg,
            fontWeight: FontWeight.bold,
            fontSize: Responsive.sp(context, 13).clamp(11.0, 15.0),
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: onPressed == null
              ? color.withValues(alpha: 0.5)
              : color,
          foregroundColor: fg,
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 2.5).clamp(10.0, 14.0),
            vertical: Responsive.vp(context, 0.9).clamp(6.0, 10.0),
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          elevation: 0,
        ),
      ),
    );
  }
}

class _ShiftQuickControlsPanel extends StatelessWidget {
  const _ShiftQuickControlsPanel({required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tourTargets = JourneyTourScope.maybeOf(context);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ShiftQuickToggleButton.trafficLight(
                key: tourTargets?.trafficLightToggle,
                controller: controller,
              ),
            ),
            SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 10.0)),
            Expanded(
              child: ShiftQuickToggleButton.assistant(
                key: tourTargets?.assistantToggle,
                controller: controller,
              ),
            ),
          ],
        ),
        SizedBox(height: Responsive.vp(context, 1.0).clamp(8.0, 10.0)),
        Row(
          children: [
            Expanded(
              child: _ShiftQuickNavigationButton(
                key: tourTargets?.trafficLightSettingsButton,
                icon: AppIcons.tune,
                title: 'Configurar\nsemáforo',
                accentColor: colors.primary,
                softColor: colors.surfaceMuted,
                onTap: () => PremiumAccessGuard().run(
                  () => Get.toNamed(AppRoutes.trafficLightSettings),
                ),
              ),
            ),
            SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 10.0)),
            Expanded(
              child: _ShiftQuickNavigationButton(
                key: tourTargets?.costsSettingsButton,
                icon: AppIcons.fuel,
                title: 'Configurar\ncustos',
                accentColor: colors.onWarningSoft,
                softColor: colors.warningSoft,
                onTap: () => PremiumAccessGuard().run(
                  () => Get.toNamed(AppRoutes.costsGainsSettings),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: Responsive.vp(context, 1.0).clamp(8.0, 10.0)),
        ShiftQuickToggleButton.recording(
          key: tourTargets?.recordingToggle,
          controller: controller,
        ),
      ],
    );
  }
}

class _ShiftQuickNavigationButton extends StatelessWidget {
  const _ShiftQuickNavigationButton({
    super.key,
    required this.icon,
    required this.title,
    required this.accentColor,
    required this.softColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color accentColor;
  final Color softColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          minHeight: Responsive.vp(context, 7.8).clamp(62.0, 66.0),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.hp(context, 2.8).clamp(10.0, 14.0),
          vertical: Responsive.vp(context, 1.05).clamp(9.0, 11.0),
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: Responsive.sp(context, 34).clamp(30.0, 36.0),
              height: Responsive.sp(context, 34).clamp(30.0, 36.0),
              decoration: BoxDecoration(
                color: softColor,
                borderRadius: AppRadius.mdAll,
              ),
              child: AppIcon(icon, color: accentColor, size: 18),
            ),
            SizedBox(width: Responsive.hp(context, 2.2).clamp(8.0, 10.0)),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                style: context.appTextTheme.labelMedium?.copyWith(
                  color: colors.textPrimary,
                  fontSize: Responsive.sp(context, 11.8).clamp(11.0, 12.5),
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShiftQuickToggleButton extends StatelessWidget {
  const ShiftQuickToggleButton.trafficLight({
    super.key,
    required this.controller,
  }) : _kind = _QuickToggleKind.trafficLight;

  const ShiftQuickToggleButton.assistant({super.key, required this.controller})
    : _kind = _QuickToggleKind.assistant;

  const ShiftQuickToggleButton.recording({super.key, required this.controller})
    : _kind = _QuickToggleKind.recording;

  final JourneyController controller;
  final _QuickToggleKind _kind;

  bool get _isTrafficLight => _kind == _QuickToggleKind.trafficLight;
  bool get _isRecording => _kind == _QuickToggleKind.recording;

  Future<void> _onRecordingTap(BuildContext context) async {
    if (controller.isRecordingBusy.value) return;
    final wasRecording = controller.isRecordingActive;
    if (!wasRecording) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Iniciar gravação?'),
          content: const Text('A gravação registra áudio e vídeo da tela.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Iniciar gravação'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    await PremiumAccessGuard().run(() async {
      if (context.mounted && controller.isRecordingActive == wasRecording) {
        await controller.toggleRecording();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final colors = context.colors;
      final isActive = _isTrafficLight
          ? controller.isAccessibilityServiceEnabled &&
                controller.isTrafficLightActive.value
          : _isRecording
          ? controller.isRecordingActive
          : controller.isAssistantActive.value;
      final activeColor = _isTrafficLight
          ? colors.positive
          : _isRecording
          ? colors.negative
          : colors.teal;
      final activeSoftColor = _isTrafficLight
          ? colors.positiveSoft
          : _isRecording
          ? colors.negativeSoft
          : colors.tealSoft;
      final inactiveColor = colors.textSecondary;
      final icon = _isTrafficLight
          ? AppIcons.traffic
          : _isRecording
          ? (isActive ? AppIcons.videocam : AppIcons.videocamOff)
          : AppIcons.spark;
      final title = _isTrafficLight
          ? 'Semáforo'
          : _isRecording
          ? 'Gravação'
          : 'Assistente';
      final status = isActive ? 'Ativo' : 'Inativo';
      final backgroundColor = isActive ? activeSoftColor : colors.surface;
      final borderColor = isActive ? activeColor : colors.borderSubtle;
      final foregroundColor = isActive ? activeColor : inactiveColor;

      return InkWell(
        onTap: _isTrafficLight
            ? () => PremiumAccessGuard().run(controller.toggleTrafficLight)
            : _isRecording
            ? () => _onRecordingTap(context)
            : () => PremiumAccessGuard().run(controller.toggleAssistant),
        borderRadius: AppRadius.lgAll,
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            minHeight: _isRecording
                ? Responsive.vp(context, 7.0).clamp(56.0, 60.0)
                : Responsive.vp(context, 7.8).clamp(62.0, 66.0),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 2.8).clamp(10.0, 14.0),
            vertical: _isRecording
                ? Responsive.vp(context, 1.25).clamp(10.0, 12.0)
                : Responsive.vp(context, 1.05).clamp(9.0, 11.0),
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: borderColor),
          ),
          child: _isRecording
              ? _RecordingToggleContent(
                  icon: icon,
                  title: title,
                  subtitle: isActive
                      ? 'Registrando o turno atual'
                      : 'Desligada no turno atual',
                  status: status,
                  foregroundColor: foregroundColor,
                  isActive: isActive,
                  activeColor: activeColor,
                  inactiveColor: inactiveColor,
                )
              : _CompactToggleContent(
                  icon: icon,
                  title: title,
                  status: status,
                  foregroundColor: foregroundColor,
                  isActive: isActive,
                  activeColor: activeColor,
                  inactiveColor: inactiveColor,
                ),
        ),
      );
    });
  }
}

class _CompactToggleContent extends StatelessWidget {
  const _CompactToggleContent({
    required this.icon,
    required this.title,
    required this.status,
    required this.foregroundColor,
    required this.isActive,
    required this.activeColor,
    required this.inactiveColor,
  });

  final IconData icon;
  final String title;
  final String status;
  final Color foregroundColor;
  final bool isActive;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: Responsive.vp(context, 0.2).clamp(1.0, 2.0)),
        Row(
          children: [
            if (isActive)
              PulseIcon(icon: icon, color: activeColor)
            else
              AppIcon(
                icon,
                color: foregroundColor,
                size: Responsive.sp(context, 17).clamp(15.0, 19.0),
              ),
            SizedBox(width: Responsive.hp(context, 1.6).clamp(6.0, 8.0)),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: isActive ? colors.textPrimary : inactiveColor,
                  fontSize: Responsive.sp(context, 12).clamp(11.0, 13.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: Responsive.vp(context, 0.7).clamp(5.0, 7.0)),
        Row(
          children: [
            Container(
              width: Responsive.sp(context, 7).clamp(6.0, 7.0),
              height: Responsive.sp(context, 7).clamp(6.0, 7.0),
              decoration: BoxDecoration(
                color: isActive ? activeColor : colors.textTertiary,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: Responsive.hp(context, 1.2).clamp(4.0, 6.0)),
            Flexible(
              child: Text(
                status,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: foregroundColor,
                  fontSize: Responsive.sp(context, 11).clamp(10.0, 12.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: Responsive.vp(context, 0.2).clamp(1.0, 2.0)),
      ],
    );
  }
}

class _RecordingToggleContent extends StatelessWidget {
  const _RecordingToggleContent({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.foregroundColor,
    required this.isActive,
    required this.activeColor,
    required this.inactiveColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String status;
  final Color foregroundColor;
  final bool isActive;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final statusColor = isActive ? activeColor : inactiveColor;

    return Row(
      children: [
        Container(
          width: Responsive.sp(context, 34).clamp(30.0, 36.0),
          height: Responsive.sp(context, 34).clamp(30.0, 36.0),
          decoration: BoxDecoration(
            color: isActive ? colors.surface : colors.surfaceMuted,
            borderRadius: AppRadius.mdAll,
          ),
          child: Center(
            child: isActive
                ? PulseIcon(icon: icon, color: activeColor)
                : AppIcon(
                    icon,
                    color: foregroundColor,
                    size: Responsive.sp(context, 18).clamp(16.0, 20.0),
                  ),
          ),
        ),
        SizedBox(width: Responsive.hp(context, 2.4).clamp(10.0, 12.0)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge?.copyWith(
                  color: isActive ? colors.textPrimary : inactiveColor,
                  fontSize: Responsive.sp(context, 13).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: Responsive.vp(context, 0.2).clamp(2.0, 4.0)),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: isActive ? activeColor : inactiveColor,
                  fontSize: Responsive.sp(context, 11).clamp(10.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: Responsive.hp(context, 2.0).clamp(8.0, 10.0)),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.hp(context, 2.0).clamp(8.0, 10.0),
            vertical: Responsive.vp(context, 0.55).clamp(5.0, 6.0),
          ),
          decoration: BoxDecoration(
            color: isActive ? colors.surface : colors.surfaceMuted,
            borderRadius: AppRadius.pillAll,
          ),
          child: Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: statusColor,
              fontSize: Responsive.sp(context, 10).clamp(9.0, 11.0),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShiftMetricChip extends StatelessWidget {
  const _ShiftMetricChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Responsive.hp(context, 2.5).clamp(8.0, 12.0),
        vertical: Responsive.vp(context, 0.5).clamp(4.0, 6.0),
      ),
      decoration: BoxDecoration(
        color: colors.onPositive.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(
            icon,
            color: colors.onPositive.withValues(alpha: 0.78),
            size: Responsive.sp(context, 14).clamp(12.0, 16.0),
          ),
          SizedBox(width: Responsive.hp(context, 1.0).clamp(4.0, 8.0)),
          Text(
            label,
            style: context.appTextTheme.labelMedium?.copyWith(
              color: colors.onPositive,
              fontWeight: FontWeight.bold,
              fontSize: Responsive.sp(context, 12).clamp(10.0, 14.0),
            ),
          ),
        ],
      ),
    );
  }
}

class PulseIcon extends StatefulWidget {
  const PulseIcon({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  State<PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<PulseIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.pulse)
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(
        begin: 0.92,
        end: 1.08,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: AppIcon(
        widget.icon,
        color: widget.color,
        size: Responsive.sp(context, 18).clamp(16.0, 20.0),
      ),
    );
  }
}

enum _QuickToggleKind { trafficLight, assistant, recording }

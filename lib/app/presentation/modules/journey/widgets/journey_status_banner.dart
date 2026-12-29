import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../journey_controller.dart';

class JourneyStatusBanner extends GetView<JourneyController> {
  const JourneyStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final message = controller.bannerMessage;
      if (message == null) {
        return const SizedBox.shrink();
      }

      final colors = context.colors;
      final textTheme = context.appTextTheme;
      final isOffline = !controller.isOnline;
      final accent = isOffline ? colors.negative : colors.warning;
      final background = isOffline ? colors.negativeSoft : colors.warningSoft;
      final foreground = isOffline
          ? colors.onNegativeSoft
          : colors.onWarningSoft;
      final icon = isOffline ? AppIcons.wifiOff : AppIcons.info;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(icon, color: accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (controller.canOpenTrackingSettings || controller.canRetry)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (controller.canOpenTrackingSettings)
                    TextButton(
                      onPressed: controller.openTrackingSettings,
                      style: TextButton.styleFrom(
                        foregroundColor: accent,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 36),
                      ),
                      child: Text(controller.trackingSettingsLabel),
                    ),
                  if (controller.canRetry)
                    TextButton(
                      onPressed: controller.retryJourneyData,
                      style: TextButton.styleFrom(
                        foregroundColor: accent,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 36),
                      ),
                      child: const Text('Tentar de novo'),
                    ),
                ],
              ),
          ],
        ),
      );
    });
  }
}

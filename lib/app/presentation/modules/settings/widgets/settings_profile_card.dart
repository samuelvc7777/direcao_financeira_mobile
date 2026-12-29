import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../settings_controller.dart';
import 'settings_profile_avatar.dart';

class SettingsProfileCard extends StatelessWidget {
  const SettingsProfileCard({super.key, required this.controller});

  final SettingsController controller;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SettingsProfileAvatar(
                  name: controller.userName.value,
                  photoBase64: controller.profilePhotoBase64.value,
                  isBusy: controller.isProfilePhotoSaving.value,
                  onTap: controller.pickProfilePhoto,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.userName.value,
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        controller.userEmail.value,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.borderSubtle),
                        ),
                        child: Text(
                          controller.planStatus.value,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final compactActions = constraints.maxWidth < 360;
                final iconOnlyReferral = constraints.maxWidth < 320;
                final showReferral = controller.canShowReferralEntryPoint.value;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            controller.planName.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.textPrimary,
                              fontSize: compactActions ? 16 : 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${controller.remainingDays.value} dias restantes',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                              fontSize: compactActions ? 12 : 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: compactActions ? 6 : 10),
                    Flexible(
                      flex: compactActions ? 2 : 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ProfileActionButton(
                              label: compactActions ? 'Plano' : 'Ver plano',
                              tooltip: 'Ver plano',
                              icon: AppIcons.openInNew,
                              color: colors.textPrimary,
                              compact: compactActions,
                              onPressed: controller.openSubscription,
                            ),
                            if (showReferral) ...[
                              SizedBox(width: compactActions ? 6 : 8),
                              _ProfileActionButton(
                                label: iconOnlyReferral ? null : 'Indicar',
                                tooltip: 'Indicar',
                                icon: AppIcons.cardGiftcard,
                                color: colors.positive,
                                compact: compactActions,
                                onPressed: controller.openReferrals,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: AppRadius.pillAll,
              child: LinearProgressIndicator(
                value: controller.planProgress.value,
                minHeight: 6,
                backgroundColor: colors.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileActionButton extends StatelessWidget {
  const _ProfileActionButton({
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.compact,
    required this.onPressed,
  });

  final String? label;
  final String tooltip;
  final IconData icon;
  final Color color;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.34)),
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 10 : (compact ? 10 : 12),
        vertical: compact ? 10 : 12,
      ),
      visualDensity: VisualDensity.compact,
      minimumSize: Size(label == null ? 40 : 0, compact ? 40 : 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
    );

    final button = label == null
        ? OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: AppIcon(icon, size: AppIconSize.sm, color: color),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: AppIcon(icon, size: AppIconSize.sm, color: color),
            label: Text(
              label!,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
            ),
          );

    return Tooltip(message: tooltip, child: button);
  }
}

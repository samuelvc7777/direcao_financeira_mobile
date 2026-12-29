import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/help_video_entity.dart';

class HelpVideoCard extends StatelessWidget {
  const HelpVideoCard({
    super.key,
    required this.video,
    required this.isSelected,
    required this.onTap,
  });

  final HelpVideoEntity video;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final accent = isSelected ? colors.accentInfo : colors.primary;
    final thumbnailUrl = video.resolvedThumbnailUrl;

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: AnimatedContainer(
          duration: AppMotion.normal,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.accentInfoSoft
                : colors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: isSelected
                  ? accent
                  : colors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 78,
                height: 54,
                decoration: BoxDecoration(
                  color: thumbnailUrl.isEmpty ? colors.surfaceMuted : null,
                  borderRadius: AppRadius.mdAll,
                  image: thumbnailUrl.isEmpty
                      ? null
                      : DecorationImage(
                          image: NetworkImage(thumbnailUrl),
                          fit: BoxFit.cover,
                        ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.scrim,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.play,
                      color: colors.onMedia,
                      size: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      video.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppIcon(
                isSelected ? AppIcons.checkCircle : AppIcons.chevronRight,
                color: isSelected ? accent : colors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/responsive.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.showBackButton = true,
    this.actions,
    this.bottom,
    this.primary = true,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final bool showBackButton;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final iconBoxSize = Responsive.sp(context, 40).clamp(36.0, 42.0);
    final iconSize = Responsive.sp(context, 20).clamp(18.0, 22.0);

    return AppBar(
      primary: primary,
      toolbarHeight: 72,
      leadingWidth: showBackButton ? 52 : 0,
      titleSpacing: AppSpacing.lg,
      backgroundColor: colors.background,
      surfaceTintColor: colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      leading: showBackButton
          ? IconButton(
              icon: AppIcon(
                AppIcons.arrowBack,
                color: colors.textPrimary,
                size: AppIconSize.lg,
              ),
              onPressed: () => Get.back(),
            )
          : null,
      title: Row(
        children: [
          if (leadingIcon != null) ...[
            Container(
              width: iconBoxSize,
              height: iconBoxSize,
              decoration: BoxDecoration(
                borderRadius: AppRadius.smAll,
                color: colors.surfaceMuted,
              ),
              child: AppIcon(
                leadingIcon!,
                color: colors.textPrimary,
                size: iconSize,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.headlineMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(72 + (bottom?.preferredSize.height ?? 0.0));
}

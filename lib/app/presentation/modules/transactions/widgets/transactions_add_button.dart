import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/utils/responsive.dart';
import '../../../widgets/scale_button.dart';

class TransactionsAddButton extends StatelessWidget {
  const TransactionsAddButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final horizontalPadding = Responsive.hp(context, 6.8).clamp(22.0, 26.0);
    final verticalPadding = Responsive.vp(context, 2.5).clamp(16.0, 20.0);
    final iconSize = Responsive.sp(context, 30).clamp(24.0, 30.0);
    final textSize = Responsive.sp(context, 18).clamp(16.0, 18.0);
    final contentSpacing = Responsive.hp(context, 2.6).clamp(8.0, 10.0);

    return ScaleButton(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: AppRadius.pillAll,
          boxShadow: AppShadows.overlay(colors),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              AppIcons.add,
              color: colors.onPrimary,
              size: iconSize,
            ),
            SizedBox(width: contentSpacing),
            Text(
              'Nova',
              style: context.appTextTheme.titleMedium?.copyWith(
                color: colors.onPrimary,
                fontSize: textSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

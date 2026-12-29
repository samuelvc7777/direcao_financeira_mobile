import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';

class RideDetailInfoCard extends StatelessWidget {
  const RideDetailInfoCard({
    super.key,
    required this.title,
    required this.items,
  });

  final String title;
  final List<RideDetailItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: EdgeInsets.all(Responsive.sp(context, 18).clamp(14.0, 22.0)),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: Responsive.vp(context, 1.4).clamp(10.0, 14.0)),
          ...items.map(
            (item) => Padding(
              padding: EdgeInsets.only(
                bottom: Responsive.vp(context, 1.2).clamp(8.0, 12.0),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(
                      Responsive.sp(context, 8).clamp(6.0, 10.0),
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: AppIcon(
                      item.icon,
                      color: colors.primary,
                      size: Responsive.sp(context, 18).clamp(16.0, 20.0),
                    ),
                  ),
                  SizedBox(
                    width: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        SizedBox(
                          height: Responsive.vp(context, 0.3).clamp(2.0, 4.0),
                        ),
                        Text(
                          item.value,
                          style: textTheme.bodyLarge?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RideDetailItem {
  const RideDetailItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;
}

import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';

class ShiftHistoryHeader extends StatelessWidget {
  const ShiftHistoryHeader({
    super.key,
    required this.onOpenMetrics,
    required this.onOpenFilter,
    required this.filterLabel,
    required this.filterIcon,
  });

  final VoidCallback onOpenMetrics;
  final VoidCallback onOpenFilter;
  final String filterLabel;
  final IconData filterIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Padding(
      padding: EdgeInsets.all(Responsive.sp(context, 20).clamp(16.0, 24.0)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(
                    Responsive.sp(context, 10).clamp(8.0, 12.0),
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: AppIcon(
                    AppIcons.workHistory,
                    color: colors.onPrimary,
                    size: Responsive.sp(context, 24).clamp(20.0, 28.0),
                  ),
                ),
                SizedBox(width: Responsive.hp(context, 4.0).clamp(12.0, 20.0)),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Turnos',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                          fontSize: Responsive.sp(
                            context,
                            20,
                          ).clamp(18.0, 22.0),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: Responsive.vp(context, 0.5)),
                      Text(
                        'Gestao de jornada',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                          fontSize: Responsive.sp(
                            context,
                            14,
                          ).clamp(12.0, 16.0),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: Responsive.hp(context, 2.0).clamp(6.0, 10.0)),
          Row(
            children: [
              IconButton(
                icon: AppIcon(
                  AppIcons.barChart,
                  color: colors.textSecondary,
                  size: Responsive.sp(context, 24).clamp(20.0, 28.0),
                ),
                onPressed: onOpenMetrics,
              ),
              InkWell(
                onTap: onOpenFilter,
                borderRadius: AppRadius.mdAll,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.hp(context, 3.0).clamp(10.0, 14.0),
                    vertical: Responsive.vp(context, 1.0).clamp(6.0, 10.0),
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Row(
                    children: [
                      AppIcon(
                        filterIcon,
                        size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                        color: colors.textSecondary,
                      ),
                      SizedBox(
                        width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                      ),
                      Text(
                        filterLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: colors.textPrimary,
                          fontSize: Responsive.sp(
                            context,
                            14,
                          ).clamp(12.0, 16.0),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

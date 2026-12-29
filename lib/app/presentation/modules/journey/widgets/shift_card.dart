import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/entities/shift_entity.dart';
import '../../../../routes/app_pages.dart';

class ShiftCard extends StatelessWidget {
  const ShiftCard({
    super.key,
    required this.shift,
    this.onDelete,
    this.isDeleting = false,
  });

  final ShiftEntity shift;
  final VoidCallback? onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: EdgeInsets.only(
        bottom: Responsive.vp(context, 1.5).clamp(8.0, 12.0),
      ),
      padding: EdgeInsets.all(Responsive.sp(context, 16.0).clamp(12.0, 20.0)),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: Responsive.sp(context, 40).clamp(36.0, 44.0),
            height: Responsive.sp(context, 40).clamp(36.0, 44.0),
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Center(
              child: Text(
                shift.index.toString(),
                style: textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: Responsive.sp(context, 16).clamp(14.0, 18.0),
                ),
              ),
            ),
          ),
          SizedBox(width: Responsive.hp(context, 4.0).clamp(12.0, 20.0)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon(
                      AppIcons.calendarToday,
                      color: colors.textSecondary,
                      size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                    ),
                    Text(
                      shift.date,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: Responsive.sp(context, 14).clamp(12.0, 16.0),
                      ),
                    ),
                    if (shift.isPendingSync) ...[
                      SizedBox(
                        width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: Responsive.hp(
                            context,
                            2.0,
                          ).clamp(6.0, 10.0),
                          vertical: Responsive.vp(context, 0.4).clamp(3.0, 5.0),
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningSoft,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          'Pendente',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onWarningSoft,
                            fontSize: Responsive.sp(
                              context,
                              11,
                            ).clamp(10.0, 12.0),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: Responsive.vp(context, 1.0).clamp(6.0, 10.0)),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.play,
                      color: colors.textSecondary,
                      size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                    ),
                    Text(
                      'Inicio: ${shift.startTime}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        fontSize: Responsive.sp(context, 14).clamp(12.0, 16.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.stop,
                      color: colors.negative,
                      size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                    ),
                    Text(
                      'Fim: ${shift.endTime}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        fontSize: Responsive.sp(context, 14).clamp(12.0, 16.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.timer,
                      color: colors.primary,
                      size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                    ),
                    SizedBox(
                      width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                    ),
                    Flexible(
                      child: Text(
                        'Tempo total: ${shift.duration}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textPrimary,
                          fontSize: Responsive.sp(
                            context,
                            14,
                          ).clamp(12.0, 16.0),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (shift.drivenKm != null || shift.hasRoute) ...[
                  SizedBox(height: Responsive.vp(context, 0.8).clamp(4.0, 8.0)),
                  if (shift.drivenKm != null)
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.route,
                          color: colors.teal,
                          size: Responsive.sp(context, 16).clamp(14.0, 18.0),
                        ),
                        SizedBox(
                          width: Responsive.hp(context, 2.0).clamp(6.0, 10.0),
                        ),
                        Text(
                          '${shift.drivenKm} km rodados',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.teal,
                            fontSize: Responsive.sp(
                              context,
                              14,
                            ).clamp(12.0, 16.0),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  if (shift.hasRoute) ...[
                    SizedBox(
                      height: Responsive.vp(context, 1.0).clamp(6.0, 10.0),
                    ),
                    InkWell(
                      onTap: () =>
                          Get.toNamed(AppRoutes.shiftRoute, arguments: shift),
                      borderRadius: AppRadius.smAll,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: Responsive.hp(
                            context,
                            3.0,
                          ).clamp(10.0, 14.0),
                          vertical: Responsive.vp(context, 0.5).clamp(4.0, 8.0),
                        ),
                        decoration: BoxDecoration(
                          color: colors.tealSoft,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.map,
                              color: colors.onTealSoft,
                              size: Responsive.sp(
                                context,
                                14,
                              ).clamp(12.0, 16.0),
                            ),
                            SizedBox(
                              width: Responsive.hp(
                                context,
                                1.5,
                              ).clamp(4.0, 8.0),
                            ),
                            Text(
                              'Ver Rota',
                              style: textTheme.labelMedium?.copyWith(
                                color: colors.onTealSoft,
                                fontSize: Responsive.sp(
                                  context,
                                  12,
                                ).clamp(10.0, 14.0),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Excluir turno',
                onPressed: isDeleting ? null : onDelete,
                icon: isDeleting
                    ? SizedBox(
                        width: Responsive.sp(context, 18).clamp(16.0, 20.0),
                        height: Responsive.sp(context, 18).clamp(16.0, 20.0),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.negative,
                        ),
                      )
                    : AppIcon(
                        AppIcons.delete,
                        color: colors.negative,
                        size: Responsive.sp(context, 22).clamp(18.0, 24.0),
                      ),
              ),
              AppIcon(
                shift.isPendingSync
                    ? AppIcons.syncProblem
                    : AppIcons.checkCircle,
                color: shift.isPendingSync ? colors.warning : colors.positive,
                size: Responsive.sp(context, 22).clamp(18.0, 24.0),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

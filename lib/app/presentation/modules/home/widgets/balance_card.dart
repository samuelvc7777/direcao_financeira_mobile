import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../home_controller.dart';
import 'home_design.dart';

class BalanceCard extends GetView<HomeController> {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Obx(() {
      final visible = controller.isBalanceVisible.value;
      if (controller.isMonthDataLoading.value) {
        return const HomeBalanceSkeleton();
      }
      return Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: design.panel(
          radius: AppRadius.md,
          color: colors.primary,
          outlined: false,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Saldo atual',
                        style: design.label.copyWith(
                          color: colors.onMediaMuted,
                        ),
                      ),
                      Text(
                        design.money(controller.saldoTotal, visible),
                        style: design.textTheme.displayLarge?.copyWith(
                          color: colors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: visible ? 'Ocultar valores' : 'Mostrar valores',
                  onPressed: controller.toggleBalanceVisibility,
                  icon: AppIcon(
                    visible ? AppIcons.visibility : AppIcons.visibilityOff,
                    size: AppIconSize.md,
                    color: colors.onPrimary,
                    filled: false,
                  ),
                  style: IconButton.styleFrom(
                    foregroundColor: colors.onPrimary,
                    backgroundColor: colors.onMediaChip,
                    fixedSize: const Size(40, 40),
                    minimumSize: const Size(40, 40),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.smAll,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.onMediaDivider)),
              ),
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: _flow(
                      design,
                      colors,
                      'Entradas',
                      controller.entradas,
                      visible,
                      colors.positive,
                      AppIcons.arrowDown,
                    ),
                  ),
                  Expanded(
                    child: _flow(
                      design,
                      colors,
                      'Saídas',
                      controller.saidas,
                      visible,
                      colors.negative,
                      AppIcons.arrowUp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _flow(
    HomeDesign design,
    AppColorTokens colors,
    String label,
    num value,
    bool visible,
    Color color,
    IconData icon,
  ) => Row(
    spacing: AppSpacing.sm,
    children: [
      homeIcon(
        icon,
        colors.onMedia.withValues(alpha: 0.92),
        color,
        size: 36,
        iconSize: AppIconSize.md - 2,
        radius: AppRadius.sm,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: design.body.copyWith(color: colors.onMediaMuted),
            ),
            Text(
              design.money(value, visible),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: design.labelLarge.copyWith(color: colors.onPrimary),
            ),
          ],
        ),
      ),
    ],
  );
}

class HomeBalanceSkeleton extends StatelessWidget {
  const HomeBalanceSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    final placeholder = colors.surfaceMuted;
    return Semantics(
      label: 'Carregando dados financeiros',
      liveRegion: true,
      child: Container(
        padding: AppSpacing.cardInsets,
        decoration: design.panel(radius: AppRadius.md, color: colors.surfaceSubtle),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _block(112, 16, AppRadius.xs, placeholder),
                _block(64, 16, AppRadius.xs, placeholder),
              ],
            ),
            _block(176, 32, AppRadius.sm, placeholder),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: _block(null, 52, AppRadius.sm, placeholder),
                  ),
                  Expanded(
                    child: _block(null, 52, AppRadius.sm, placeholder),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block(double? width, double height, double radius, Color color) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: AppRadius.custom(radius),
        ),
      );
}

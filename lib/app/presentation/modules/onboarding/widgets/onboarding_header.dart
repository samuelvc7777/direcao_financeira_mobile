import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';

import '../../../../core/theme/app_spacing.dart';
import 'onboarding_rive_scene.dart';

class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({super.key});
  static const String _logoAsset =
      'assets/images/simbolo_direcao_financeira.png';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final isDark = colors.isDark;

    final foregroundColor = isDark ? colors.onMedia : colors.textPrimary;
    return CustomPaint(
      painter: isDark
          ? OnboardingScenePainter(
              colors: [
                colors.scrim.withValues(alpha: 0.65),
                colors.transparent,
              ],
            )
          : null,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              ClipOval(
                child: Image.asset(
                  _logoAsset,
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                  semanticLabel: 'Logo Direção Financeira',
                  errorBuilder: (context, error, stackTrace) =>
                      Container(width: 34, height: 34, color: colors.primary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  'Direção Financeira',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

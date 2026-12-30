import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';

class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    super.key,
    required this.actionLabel,
    required this.actionSemanticLabel,
    required this.onActionPressed,
    required this.reduceMotion,
    this.isActionEnabled = true,
  });

  static const String _logoAsset =
      'assets/images/simbolo_direcao_financeira.png';

  final String actionLabel;
  final String actionSemanticLabel;
  final VoidCallback onActionPressed;
  final bool reduceMotion;
  final bool isActionEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final isDark = colors.isDark;

    final foregroundColor = isDark ? colors.onMedia : colors.textPrimary;
    final pillBackground = isDark
        ? colors.surface.withValues(alpha: 0.72)
        : colors.onMedia.withValues(alpha: 0.48);
    final pillBorder = isDark
        ? colors.onMediaDivider
        : colors.onMedia.withValues(alpha: 0.25);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.scrim.withValues(alpha: 0.65),
                  colors.transparent,
                ],
              )
            : null,
      ),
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
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                button: true,
                enabled: isActionEnabled,
                label: actionSemanticLabel,
                child: Material(
                  color: pillBackground,
                  shape: StadiumBorder(side: BorderSide(color: pillBorder)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: isActionEnabled ? onActionPressed : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 74,
                        minHeight: 40,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : AppMotion.normal,
                            switchInCurve: AppMotion.standard,
                            switchOutCurve: AppMotion.standard,
                            child: Text(
                              actionLabel,
                              key: ValueKey(actionLabel),
                              maxLines: 1,
                              style: textTheme.labelLarge?.copyWith(
                                color: foregroundColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

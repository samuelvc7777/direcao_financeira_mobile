import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';

class GlobalUpdateBannerOverlay extends StatelessWidget {
  const GlobalUpdateBannerOverlay({
    super.key,
    required this.show,
    required this.child,
    required this.onUpdate,
    required this.onCancel,
    this.forceUpdate = false,
    this.badgeText = 'PLAY STORE',
  });

  final bool show;
  final Widget child;
  final VoidCallback onUpdate;
  final VoidCallback onCancel;
  final bool forceUpdate;
  final String badgeText;

  @override
  Widget build(BuildContext context) {
    if (!show) {
      return child;
    }

    final colors = context.colors;

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: ColoredBox(color: colors.scrim),
          ),
        ),
        Positioned.fill(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: _UpdateBannerCard(
                    badgeText: badgeText.trim().isEmpty
                        ? 'PLAY STORE'
                        : badgeText.trim(),
                    forceUpdate: forceUpdate,
                    onUpdate: onUpdate,
                    onCancel: onCancel,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UpdateBannerCard extends StatelessWidget {
  const _UpdateBannerCard({
    required this.badgeText,
    required this.forceUpdate,
    required this.onUpdate,
    required this.onCancel,
  });

  final String badgeText;
  final bool forceUpdate;
  final VoidCallback onUpdate;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Material(
      color: colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
          boxShadow: AppShadows.overlay(colors),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.positiveSoft,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: AppIcon(
                      AppIcons.systemUpdate,
                      color: colors.onPositiveSoft,
                      size: AppIconSize.xl,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _Badge(text: badgeText),
                            Text(
                              'ATUALIZACAO RECOMENDADA',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Nova versao disponivel',
                          style: textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Atualize para receber melhorias, correcoes importantes e mais estabilidade no Direcao Financeira.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: onUpdate,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  minimumSize: const Size.fromHeight(50),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.smAll,
                  ),
                ),
                child: const Text('ATUALIZAR AGORA'),
              ),
              if (!forceUpdate) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.smAll,
                    ),
                  ),
                  child: const Text('Agora nao'),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                'A atualizacao sera aberta pela Play Store. Voce pode continuar usando esta versao por enquanto.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.positiveSoft,
        borderRadius: AppRadius.xsAll,
        border: Border.all(color: colors.positive.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          text,
          style: context.appTextTheme.labelSmall?.copyWith(
            color: colors.onPositiveSoft,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

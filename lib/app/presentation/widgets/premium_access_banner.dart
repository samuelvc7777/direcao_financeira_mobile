import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/entities/help_video_entity.dart';

enum PremiumPlan { monthly, yearly }

class PremiumAccessBanner extends StatefulWidget {
  const PremiumAccessBanner({
    super.key,
    required this.onViewSubscription,
    this.onStartTrial,
    this.onRestoreSubscription,
    this.demoVideo,
    this.onWatchDemoVideo,
    this.onContinue,
    this.continueLabel,
  });

  final VoidCallback onViewSubscription;
  final ValueChanged<PremiumPlan>? onStartTrial;
  final VoidCallback? onRestoreSubscription;
  final HelpVideoEntity? demoVideo;
  final VoidCallback? onWatchDemoVideo;
  final VoidCallback? onContinue;
  final String? continueLabel;

  @override
  State<PremiumAccessBanner> createState() => _PremiumAccessBannerState();
}

class _PremiumAccessBannerState extends State<PremiumAccessBanner> {
  PremiumPlan selectedPlan = PremiumPlan.monthly;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth <= 360
              ? AppSpacing.xs
              : AppSpacing.sm;
          final availableWidth = constraints.maxWidth - horizontalPadding * 2;
          final cardWidth = availableWidth < 260
              ? 260.0
              : (availableWidth > 640 ? 640.0 : availableWidth);
          final maxCardHeight =
              constraints.maxHeight - 18 - (bottomPadding == 0 ? 0 : 4);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSpacing.xs + 2,
              horizontalPadding,
              AppSpacing.sm + (bottomPadding == 0 ? 0 : 4),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: cardWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxCardHeight),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: _PremiumTrialCard(
                      selectedPlan: selectedPlan,
                      onSelectPlan: (plan) =>
                          setState(() => selectedPlan = plan),
                      onStartTrial: widget.onStartTrial == null
                          ? null
                          : () => widget.onStartTrial!(selectedPlan),
                      onViewPlans: widget.onViewSubscription,
                      onRestoreSubscription: widget.onRestoreSubscription,
                      demoVideo: widget.demoVideo,
                      onWatchDemoVideo: widget.onWatchDemoVideo,
                      onContinue: widget.onContinue,
                      continueLabel: widget.continueLabel,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PremiumTrialCard extends StatelessWidget {
  const _PremiumTrialCard({
    required this.selectedPlan,
    required this.onSelectPlan,
    required this.onViewPlans,
    this.onStartTrial,
    this.onRestoreSubscription,
    this.demoVideo,
    this.onWatchDemoVideo,
    this.onContinue,
    this.continueLabel,
  });

  final PremiumPlan selectedPlan;
  final ValueChanged<PremiumPlan> onSelectPlan;
  final VoidCallback? onStartTrial;
  final VoidCallback onViewPlans;
  final VoidCallback? onRestoreSubscription;
  final HelpVideoEntity? demoVideo;
  final VoidCallback? onWatchDemoVideo;
  final VoidCallback? onContinue;
  final String? continueLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final compact = MediaQuery.sizeOf(context).width <= 360;

    return Container(
      constraints: const BoxConstraints(maxWidth: 640),
      padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
        boxShadow: AppShadows.overlay(colors),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _TopPremiumRow(),
          const SizedBox(height: AppSpacing.lg),
          const _TrialHero(),
          if (demoVideo != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _DemoVideoPreview(video: demoVideo!, onTap: onWatchDemoVideo),
          ],
          const SizedBox(height: AppSpacing.lg),
          const _PlansHeader(),
          const SizedBox(height: AppSpacing.md),
          _PlanTile(
            title: 'Mensal',
            description: 'Ideal para começar sem compromisso.',
            price: 'R\$ 24,99',
            period: '/mês',
            selected: selectedPlan == PremiumPlan.monthly,
            onTap: () => onSelectPlan(PremiumPlan.monthly),
          ),
          const SizedBox(height: AppSpacing.md),
          _PlanTile(
            title: 'Anual',
            description: 'Também começa com 7 dias grátis.',
            price: 'R\$ 249,00',
            period: '/ano',
            badge: 'MELHOR VALOR',
            selected: selectedPlan == PremiumPlan.yearly,
            onTap: () => onSelectPlan(PremiumPlan.yearly),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _FeatureList(),
          const SizedBox(height: AppSpacing.xl),
          _StartTrialButton(onPressed: onStartTrial),
          const SizedBox(height: AppSpacing.md),
          _SecondaryActionsRow(
            onViewPlans: onViewPlans,
            onRestoreSubscription: onRestoreSubscription,
          ),
          if (onContinue != null) ...[
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: onContinue,
              child: Text(continueLabel ?? 'Agora não, continuar'),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Usuários novos têm 7 dias grátis. Depois, continuam no plano escolhido: R\$ 24,99/mês ou R\$ 249,00/ano.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _DemoVideoPreview extends StatelessWidget {
  const _DemoVideoPreview({required this.video, required this.onTap});

  final HelpVideoEntity video;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final thumbnailUrl = video.resolvedThumbnailUrl;
    final compact = MediaQuery.sizeOf(context).width <= 360;

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: AppRadius.smAll,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    alignment: Alignment.center,
                    children: [
                      if (thumbnailUrl.isEmpty)
                        ColoredBox(color: colors.mediaBackground)
                      else
                        Image.network(
                          thumbnailUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              ColoredBox(color: colors.mediaBackground),
                        ),
                      ColoredBox(color: colors.scrim),
                      Positioned(
                        top: AppSpacing.md,
                        left: AppSpacing.md,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colors.onMediaChip,
                            borderRadius: AppRadius.xsAll,
                            border: Border.all(color: colors.onMediaDivider),
                          ),
                          child: Text(
                            'VIDEO DEMONSTRATIVO',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onMedia,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: compact ? 52 : 60,
                          height: compact ? 52 : 60,
                          decoration: BoxDecoration(
                            color: colors.onMedia,
                            shape: BoxShape.circle,
                          ),
                          child: AppIcon(
                            AppIcons.play,
                            color: colors.mediaBackground,
                            size: compact ? 34 : 40,
                          ),
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.md,
                        right: AppSpacing.md,
                        bottom: AppSpacing.md,
                        child: Text(
                          video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.onMedia,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  AppIcon(
                    AppIcons.touchApp,
                    color: colors.textPrimary,
                    size: AppIconSize.sm,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Toque para assistir e ver como o app funciona na prática.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: Divider(color: colors.borderSubtle)),
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      'Assistir agora',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: colors.borderSubtle)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopPremiumRow extends StatelessWidget {
  const _TopPremiumRow();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.inverseSurface,
            borderRadius: AppRadius.smAll,
          ),
          child: AppIcon(
            AppIcons.spark,
            color: colors.onInverseSurface,
            size: AppIconSize.lg,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: colors.warningSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: colors.warning,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'PREMIUM',
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onWarningSoft,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TrialHero extends StatelessWidget {
  const _TrialHero();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                AppIcons.checkCircle,
                color: colors.positive,
                size: AppIconSize.sm,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  'TESTE GRÁTIS PARA NOVOS USUÁRIOS',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.positive,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('7 dias grátis', style: textTheme.displayLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Comece agora, explore todos os recursos premium e escolha o melhor plano para continuar depois.',
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PlansHeader extends StatelessWidget {
  const _PlansHeader();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(
            child: Text('Escolha seu plano', style: textTheme.titleSmall),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'ambos com teste grátis',
              textAlign: TextAlign.end,
              style: textTheme.bodySmall?.copyWith(color: colors.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.title,
    required this.description,
    required this.price,
    required this.period,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String description;
  final String price;
  final String period;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          decoration: BoxDecoration(
            color: selected ? colors.surfaceMuted : colors.surfaceSubtle,
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: selected ? colors.borderStrong : colors.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.mdAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Row(
                children: [
                  _PlanRadio(selected: selected),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          description,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(price, style: textTheme.headlineSmall),
                      Text(
                        period,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            top: -10,
            right: AppSpacing.md,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.positive,
                borderRadius: AppRadius.xsAll,
              ),
              child: Text(
                badge!,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onPositive,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanRadio extends StatelessWidget {
  const _PlanRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedContainer(
      duration: AppMotion.fast,
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? colors.primary : colors.transparent,
        border: Border.all(
          color: selected ? colors.primary : colors.textSecondary,
          width: 2,
        ),
      ),
      child: selected
          ? AppIcon(AppIcons.check, color: colors.onPrimary, size: 12)
          : null,
    );
  }
}

class _FeatureList extends StatelessWidget {
  const _FeatureList();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _FeatureItem(
          text: 'Controle completo de corridas, ganhos, cartões e despesas.',
        ),
        SizedBox(height: AppSpacing.md),
        _FeatureItem(
          text: 'Dados salvos com segurança mesmo durante o bloqueio.',
        ),
        SizedBox(height: AppSpacing.md),
        _FeatureItem(text: 'Cancele quando quiser antes do teste acabar.'),
      ],
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: colors.positiveSoft,
            borderRadius: AppRadius.xsAll,
          ),
          child: AppIcon(
            AppIcons.check,
            color: colors.onPositiveSoft,
            size: AppIconSize.xs,
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _StartTrialButton extends StatelessWidget {
  const _StartTrialButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.surfaceMuted,
          disabledForegroundColor: colors.textTertiary,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          elevation: 0,
        ),
        child: Text(
          'COMEÇAR TESTE GRÁTIS',
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            color: onPressed == null ? colors.textTertiary : colors.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SecondaryActionsRow extends StatelessWidget {
  const _SecondaryActionsRow({
    required this.onViewPlans,
    required this.onRestoreSubscription,
  });

  final VoidCallback onViewPlans;
  final VoidCallback? onRestoreSubscription;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        _TextActionButton(label: 'Ver planos', onTap: onViewPlans),
        Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: colors.textTertiary,
            shape: BoxShape.circle,
          ),
        ),
        _TextActionButton(
          label: 'Já tenho assinatura',
          onTap: onRestoreSubscription,
        ),
      ],
    );
  }
}

class _TextActionButton extends StatelessWidget {
  const _TextActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: onTap == null ? colors.textTertiary : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

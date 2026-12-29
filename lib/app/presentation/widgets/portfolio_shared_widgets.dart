import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import 'custom_filled_button.dart';

class PortfolioPageLayout extends StatelessWidget {
  const PortfolioPageLayout({
    super.key,
    required this.accentColor,
    required this.summary,
    required this.metrics,
    required this.activeCount,
    required this.inactiveCount,
    required this.activeSectionTitle,
    required this.activeItems,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.onCreate,
    this.inactiveSectionTitle,
    this.inactiveItems = const [],
  });

  final Color accentColor;
  final Widget summary;
  final List<PortfolioMetricData> metrics;
  final int activeCount;
  final int inactiveCount;
  final String activeSectionTitle;
  final List<Widget> activeItems;
  final String? inactiveSectionTitle;
  final List<Widget> inactiveItems;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width < 360 ? AppSpacing.md : AppSpacing.lg;

    if (activeItems.isEmpty && inactiveItems.isEmpty) {
      return _PortfolioBackground(
        child: ListView(
          physics: const ClampingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSpacing.md,
            horizontalPadding,
            120,
          ),
          children: [
            summary,
            const SizedBox(height: AppSpacing.lg),
            PortfolioEmptyState(
              icon: emptyIcon,
              title: emptyTitle,
              message: emptyMessage,
              accentColor: accentColor,
              actionLabel: 'Cadastrar agora',
              onPressed: onCreate,
            ),
          ],
        ),
      );
    }

    return _PortfolioBackground(
      child: ListView(
        physics: const ClampingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSpacing.md,
          horizontalPadding,
          120,
        ),
        children: [
          summary,
          const SizedBox(height: AppSpacing.lg),
          _MetricsGrid(metrics: metrics),
          const SizedBox(height: AppSpacing.xxl),
          _SectionCountPills(
            accentColor: accentColor,
            activeCount: activeCount,
            inactiveCount: inactiveCount,
          ),
          const SizedBox(height: AppSpacing.lg),
          PortfolioSectionHeader(
            title: activeSectionTitle,
            subtitle:
                '$activeCount itens disponíveis para movimentar e acompanhar.',
            accentColor: accentColor,
          ),
          const SizedBox(height: AppSpacing.md),
          ...activeItems,
          if (inactiveItems.isNotEmpty && inactiveSectionTitle != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            PortfolioSectionHeader(
              title: inactiveSectionTitle!,
              subtitle:
                  '$inactiveCount itens pausados, mas preservados no seu histórico.',
              accentColor: accentColor,
              subtle: true,
            ),
            const SizedBox(height: AppSpacing.md),
            ...inactiveItems,
          ],
        ],
      ),
    );
  }
}

class PortfolioMetricData {
  const PortfolioMetricData({
    required this.label,
    required this.value,
    required this.icon,
    this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? tint;
}

class PortfolioHeroCard extends StatelessWidget {
  const PortfolioHeroCard({
    super.key,
    required this.accentColor,
    required this.title,
    required this.value,
    required this.caption,
    required this.badge,
    required this.icon,
    required this.stats,
  });

  final Color accentColor;
  final String title;
  final String value;
  final String caption;
  final String badge;
  final IconData icon;
  final List<PortfolioHeroStatData> stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.inverseSurface,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: AppIcon(
                    icon,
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
                    color: colors.surfaceMuted,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    badge,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              title,
              style: textTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: textTheme.displayLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              caption,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [for (final stat in stats) _HeroStatChip(data: stat)],
            ),
          ],
        ),
      ),
    );
  }
}

class PortfolioHeroStatData {
  const PortfolioHeroStatData({
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;
}

class PortfolioSectionHeader extends StatelessWidget {
  const PortfolioSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    this.subtle = false,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          width: 4,
          height: 36,
          decoration: BoxDecoration(
            color: subtle ? colors.borderSubtle : colors.primary,
            borderRadius: AppRadius.pillAll,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xxs),
              Text(subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class PortfolioItemCard extends StatelessWidget {
  const PortfolioItemCard({
    super.key,
    required this.accentColor,
    required this.leadingIcon,
    required this.title,
    required this.subtitle,
    required this.primaryValue,
    required this.secondaryValue,
    required this.metaItems,
    required this.onTap,
    this.progress,
    this.isInactive = false,
    this.trailingBadge,
  });

  final Color accentColor;
  final IconData leadingIcon;
  final String title;
  final String subtitle;
  final String primaryValue;
  final String secondaryValue;
  final List<String> metaItems;
  final VoidCallback onTap;
  final double? progress;
  final bool isInactive;
  final String? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final isColored = !isInactive;
    final cardColor = isColored ? accentColor : colors.surfaceSubtle;
    final fg = isColored ? colors.contrastOn(accentColor) : colors.textPrimary;
    final fgMuted = isColored
        ? fg.withValues(alpha: 0.8)
        : colors.textSecondary;
    final chipBg = isColored ? fg.withValues(alpha: 0.14) : colors.surfaceMuted;

    return Opacity(
      opacity: isInactive ? 0.72 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Material(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdAll,
            side: BorderSide(
              color: isColored ? colors.transparent : colors.borderSubtle,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.mdAll,
            child: Padding(
              padding: AppSpacing.cardInsets,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: AppIcon(
                          leadingIcon,
                          color: fg,
                          size: AppIconSize.lg,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(color: fg),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: fgMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (trailingBadge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            trailingBadge!,
                            style: textTheme.labelSmall?.copyWith(color: fg),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _ValueBlock(
                          label: 'Principal',
                          value: primaryValue,
                          labelColor: fgMuted,
                          valueColor: fg,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _ValueBlock(
                          label: 'Complemento',
                          value: secondaryValue,
                          labelColor: fgMuted,
                          valueColor: fg,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: progress!.clamp(0.0, 1.0),
                        backgroundColor: isColored
                            ? fg.withValues(alpha: 0.2)
                            : colors.surfaceMuted,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isColored
                              ? fg
                              : (progress! >= 0.9
                                    ? colors.negative
                                    : colors.primary),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final item in metaItems)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            item,
                            style: textTheme.labelSmall?.copyWith(color: fg),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PortfolioEmptyState extends StatelessWidget {
  const PortfolioEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.accentColor,
    required this.actionLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accentColor;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surfaceMuted,
            ),
            child: AppIcon(
              icon,
              size: AppIconSize.xxl,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xxl),
          CustomFilledButton(text: actionLabel, onPressed: onPressed),
        ],
      ),
    );
  }
}

class PortfolioErrorState extends StatelessWidget {
  const PortfolioErrorState({
    super.key,
    required this.title,
    required this.message,
    required this.accentColor,
    required this.onRetry,
  });

  final String title;
  final String message;
  final Color accentColor;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return _PortfolioBackground(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.warningSoft,
                    ),
                    child: AppIcon(
                      AppIcons.error,
                      color: colors.onWarningSoft,
                      size: AppIconSize.xl,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  CustomFilledButton(
                    text: 'Tentar novamente',
                    onPressed: onRetry,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortfolioBackground extends StatelessWidget {
  const _PortfolioBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: child,
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics});

  final List<PortfolioMetricData> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 520 ? 2 : 4;
        const spacing = AppSpacing.md;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final metric in metrics)
              SizedBox(width: itemWidth, child: _MetricCard(data: metric)),
          ],
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final PortfolioMetricData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final tint = data.tint ?? colors.textPrimary;

    return Container(
      padding: AppSpacing.cardInsets,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(data.icon, color: tint, size: AppIconSize.md),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(data.label, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SectionCountPills extends StatelessWidget {
  const _SectionCountPills({
    required this.accentColor,
    required this.activeCount,
    required this.inactiveCount,
  });

  final Color accentColor;
  final int activeCount;
  final int inactiveCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: AppSpacing.sm + 2,
      runSpacing: AppSpacing.sm + 2,
      children: [
        _CountPill(
          label: '$activeCount ativos',
          background: colors.primary,
          foreground: colors.onPrimary,
        ),
        _CountPill(
          label: '$inactiveCount inativos',
          background: colors.surfaceMuted,
          foreground: colors.textSecondary,
        ),
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: context.appTextTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip({required this.data});

  final PortfolioHeroStatData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 116),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.label,
            style: textTheme.labelSmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            data.value,
            style: textTheme.titleSmall?.copyWith(
              color: data.highlight ?? colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueBlock extends StatelessWidget {
  const _ValueBlock({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.appTextTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelSmall?.copyWith(color: labelColor)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(color: valueColor),
        ),
      ],
    );
  }
}

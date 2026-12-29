import 'package:flutter/material.dart';

import '../../core/theme/app_color_tokens.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../modules/home/widgets/home_design.dart';

enum FinanceSection {
  accounts(
    'Minhas contas',
    'Gerencie suas contas e saldos',
    'Suas contas',
    'Adicionar conta',
    AppIcons.wallet,
  ),
  cards(
    'Meus cartões',
    'Gerencie seus cartões e faturas',
    'Seus cartões',
    'Adicionar cartão',
    AppIcons.creditCard,
  );

  const FinanceSection(
    this.title,
    this.subtitle,
    this.listTitle,
    this.addLabel,
    this.icon,
  );

  final String title;
  final String subtitle;
  final String listTitle;
  final String addLabel;
  final IconData icon;

  Color dot(AppColorTokens colors) => switch (this) {
    accounts => colors.teal,
    cards => colors.purple,
  };

  Color container(HomeDesign design) => switch (this) {
    accounts => design.colors.tealSoft,
    cards => design.colors.purpleSoft,
  };

  Color onContainer(HomeDesign design) => switch (this) {
    accounts => design.colors.onTealSoft,
    cards => design.colors.onPurpleSoft,
  };

  Color accent(HomeDesign design) => design.colors.primary;

  Color onAccent(HomeDesign design) => design.colors.onPrimary;
}

class FinancePage extends StatelessWidget {
  const FinancePage({
    super.key,
    required this.section,
    required this.child,
    this.title,
    this.subtitle,
    this.footer,
    this.onBack,
  });

  final FinanceSection section;
  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  decoration: footer == null
                      ? null
                      : BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: colors.borderSubtle),
                          ),
                        ),
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Voltar',
                        onPressed: onBack ?? () => Navigator.maybePop(context),
                        icon: const AppIcon(
                          AppIcons.arrowBack,
                          size: AppIconSize.md,
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(40),
                          padding: EdgeInsets.zero,
                          backgroundColor: colors.surfaceSubtle,
                          foregroundColor: colors.textPrimary,
                          side: BorderSide(color: colors.borderSubtle),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.smAll,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      homeIcon(
                        section.icon,
                        section.container(design),
                        section.onContainer(design),
                        radius: AppRadius.sm,
                        iconSize: AppIconSize.lg,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title ?? section.title,
                                style: design.headline,
                              ),
                            ),
                            Text(
                              subtitle ?? section.subtitle,
                              style: design.body,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
                ?footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FinanceSectionTitle extends StatelessWidget {
  const FinanceSectionTitle({
    super.key,
    required this.section,
    this.title,
    this.onAdd,
  });

  final FinanceSection section;
  final String? title;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: section.dot(colors),
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title ?? section.listTitle, style: design.heading),
          ),
        ),
        if (onAdd != null)
          FilledButton.icon(
            onPressed: onAdd,
            icon: AppIcon(
              AppIcons.add,
              size: AppIconSize.sm,
              color: colors.onPrimary,
            ),
            label: Text(
              section.addLabel,
              style: design.label.copyWith(color: colors.onPrimary),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + 2,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.smAll,
              ),
            ),
          ),
      ],
    );
  }
}

class FinanceEditButton extends StatelessWidget {
  const FinanceEditButton({
    super.key,
    required this.section,
    required this.label,
    required this.onPressed,
  });

  final FinanceSection section;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final color = design.colors.accentInfo;
    return TextButton.icon(
      onPressed: onPressed,
      icon: AppIcon(AppIcons.edit, size: AppIconSize.sm, color: color),
      label: Text(label, style: design.label.copyWith(color: color)),
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class FinanceEmpty extends StatelessWidget {
  const FinanceEmpty({
    super.key,
    required this.section,
    required this.title,
    required this.message,
    required this.onAdd,
  });

  final FinanceSection section;
  final String title;
  final String message;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - AppSpacing.xl).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: design.panel(radius: AppRadius.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.md,
                children: [
                  homeIcon(
                    section.icon,
                    section.container(design),
                    section.onContainer(design),
                    size: 52,
                    iconSize: AppIconSize.xl,
                    radius: AppRadius.md,
                  ),
                  Column(
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: design.heading,
                      ),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: context.appTextTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onAdd,
                      icon: AppIcon(
                        AppIcons.add,
                        size: AppIconSize.md,
                        color: colors.onPrimary,
                      ),
                      label: Text(section.addLabel),
                      style: financeButtonStyle(
                        design,
                        colors.primary,
                        colors.onPrimary,
                      ),
                    ),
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

ButtonStyle financeButtonStyle(
  HomeDesign design,
  Color background,
  Color foreground,
) => FilledButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  textStyle: design.labelLarge,
  minimumSize: const Size(0, 50),
  shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
);

class FinanceLoading extends StatefulWidget {
  const FinanceLoading({super.key, required this.section});
  final FinanceSection section;

  @override
  State<FinanceLoading> createState() => _FinanceLoadingState();
}

class _FinanceLoadingState extends State<FinanceLoading>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.pulse,
    lowerBound: .5,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = design.colors;
    final accounts = widget.section == FinanceSection.accounts;
    Widget bar(double width, double height, {double? radius}) => Container(
      width: width,
      height: height,
      decoration: design.panel(
        radius: radius ?? AppRadius.xs,
        color: colors.surfaceMuted,
        outlined: false,
      ),
    );

    final content = ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        Container(
          padding: EdgeInsets.all(accounts ? AppSpacing.xl : AppSpacing.lg),
          decoration: design.panel(
            radius: AppRadius.md,
            color: colors.surfaceSubtle,
            outlined: false,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              bar(96, 16),
              bar(176, 32, radius: AppRadius.sm),
              if (accounts)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: bar(144, 12),
                )
              else
                Container(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: colors.borderSubtle)),
                  ),
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      Expanded(
                        child: bar(double.infinity, 36, radius: AppRadius.sm),
                      ),
                      Expanded(
                        child: bar(double.infinity, 36, radius: AppRadius.sm),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Align(alignment: Alignment.centerLeft, child: bar(128, 20)),
        for (var index = 0; index < 2; index++)
          Container(
            margin: const EdgeInsets.only(top: AppSpacing.md),
            padding: AppSpacing.cardInsets,
            decoration: design.panel(),
            child: Column(
              spacing: AppSpacing.md,
              children: [
                Row(
                  spacing: AppSpacing.md,
                  children: [
                    bar(
                      40,
                      40,
                      radius: accounts ? AppRadius.pill : AppRadius.sm,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.sm,
                        children: [bar(128, 16), bar(96, 12)],
                      ),
                    ),
                    if (accounts) bar(72, 20),
                  ],
                ),
                if (!accounts) bar(double.infinity, 8),
              ],
            ),
          ),
      ],
    );
    return Semantics(
      liveRegion: true,
      label: accounts ? 'Carregando contas' : 'Carregando cartões',
      child: FadeTransition(opacity: _pulse, child: content),
    );
  }
}

class FinanceLoadError extends StatelessWidget {
  const FinanceLoadError(this.message, this.onRetry, {super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Center(
      child: ListView(
        shrinkWrap: true,
        padding: AppSpacing.cardInsets,
        children: [
          Text(message, textAlign: TextAlign.center, style: design.body),
          const SizedBox(height: AppSpacing.md),
          TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
        ],
      ),
    );
  }
}

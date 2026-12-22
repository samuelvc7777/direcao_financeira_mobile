import 'package:flutter/material.dart';

import '../modules/home/widgets/home_design.dart';

enum FinanceSection {
  accounts(
    'Minhas contas',
    'Gerencie suas contas e saldos',
    'Suas contas',
    'Adicionar conta',
    Icons.account_balance_wallet,
    HomeDesign.cyan,
  ),
  cards(
    'Meus cartões',
    'Gerencie seus cartões e faturas',
    'Seus cartões',
    'Adicionar cartão',
    Icons.credit_card,
    HomeDesign.violet,
  );

  const FinanceSection(
    this.title,
    this.subtitle,
    this.listTitle,
    this.addLabel,
    this.icon,
    this.dot,
  );

  final String title;
  final String subtitle;
  final String listTitle;
  final String addLabel;
  final IconData icon;
  final Color dot;

  Color container(HomeDesign design) => switch (this) {
    accounts => design.tone(0xffd8f6ff, 0xff004e5c),
    cards => design.purple,
  };

  Color onContainer(HomeDesign design) => switch (this) {
    accounts => design.tone(0xff001f26, 0xffd8f6ff),
    cards => design.onPurple,
  };

  Color accent(HomeDesign design) => switch (this) {
    accounts => design.tone(0xff00687a, 0xff4cd7f6),
    cards => design.tone(0xff5516be, 0xffd0bcff),
  };

  Color onAccent(HomeDesign design) => switch (this) {
    accounts => design.tone(0xffffffff, 0xff003640),
    cards => design.tone(0xffffffff, 0xff3c0091),
  };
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
    return Scaffold(
      backgroundColor: design.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: footer == null
                      ? null
                      : BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: design.outline.withValues(alpha: .6),
                            ),
                          ),
                        ),
                  child: Row(
                    spacing: 12,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Voltar',
                        onPressed: onBack ?? () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back, size: 20),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(40),
                          padding: EdgeInsets.zero,
                          backgroundColor: design.surface,
                          foregroundColor: design.ink,
                          side: BorderSide(color: design.outline),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      homeIcon(
                        section.icon,
                        section.container(design),
                        section.onContainer(design),
                        radius: 12,
                        iconSize: 24,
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
    return Row(
      spacing: 8,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: section.dot, shape: BoxShape.circle),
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
            icon: const Icon(Icons.add, size: 16),
            label: Text(
              section.addLabel,
              style: design.label.copyWith(color: section.onContainer(design)),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: section.container(design),
              foregroundColor: section.onContainer(design),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
    final color = section.accent(design);
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.edit_outlined, size: 16),
      label: Text(label, style: design.label.copyWith(color: color)),
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 20).clamp(0, double.infinity),
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: design.panel(radius: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  homeIcon(
                    section.icon,
                    section.container(design),
                    section.onContainer(design),
                    size: 56,
                    iconSize: 30,
                  ),
                  Column(
                    spacing: 4,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: design.heading,
                      ),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: design.style(14, 20, color: design.muted),
                      ),
                    ],
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add, size: 20),
                      label: Text(section.addLabel),
                      style: financeButtonStyle(
                        design,
                        section.accent(design),
                        section.onAccent(design),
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
  minimumSize: const Size(0, 48),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    duration: const Duration(seconds: 1),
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
    final accounts = widget.section == FinanceSection.accounts;
    Widget bar(double width, double height, {double? radius}) => Container(
      width: width,
      height: height,
      decoration: design.panel(
        radius: radius ?? height / 2,
        color: design.tone(0xffe3e1eb, 0xff33343c),
        outlined: false,
      ),
    );

    final content = ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      children: [
        Container(
          padding: EdgeInsets.all(accounts ? 20 : 16),
          decoration: design.panel(
            radius: 20,
            color: design.container,
            outlined: false,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              bar(96, 16),
              bar(176, 32, radius: 12),
              if (accounts)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: bar(144, 12),
                )
              else
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: design.outline)),
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(child: bar(double.infinity, 36, radius: 8)),
                      Expanded(child: bar(double.infinity, 36, radius: 8)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerLeft, child: bar(128, 20)),
        for (var index = 0; index < 2; index++)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(16),
            decoration: design.panel(),
            child: Column(
              spacing: 12,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    bar(40, 40, radius: accounts ? 20 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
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
        padding: const EdgeInsets.all(16),
        children: [
          Text(message, textAlign: TextAlign.center, style: design.body),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Tentar novamente')),
        ],
      ),
    );
  }
}

part of 'operational_metrics_section.dart';

class _CostDetailGroupCard extends StatelessWidget {
  const _CostDetailGroupCard({
    required this.title,
    required this.totalCents,
    required this.items,
    required this.accentColor,
    required this.softColor,
    required this.icon,
  });

  final String title;
  final int totalCents;
  final List<OperationalCostBreakdownItem> items;
  final Color accentColor;
  final Color softColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: softColor,
                  borderRadius: AppRadius.smAll,
                ),
                child: AppIcon(icon, color: accentColor, size: 13),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
              Text(
                _formatCurrencyPtBr(totalCents),
                style: textTheme.labelMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in items) ...[
            _CostDetailRow(
              label: item.label,
              value: _formatCurrencyPtBr(item.amountCents),
            ),
            if (item != items.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _OperationalSummaryWidget extends GetView<JourneyController> {
  const _OperationalSummaryWidget();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Obx(() {
        final summary = controller.operationalSummaryData;
        final lucro = summary.netEarningsCents;
        final ganhos = summary.grossEarningsCents;
        final custos = summary.totalCostsCents;
        final viagens = summary.totalRides;
        final margem = summary.margin;
        final isPositivo = summary.isPositive;
        final isLoading = controller.isPeriodDataLoading.value;
        final mainColor = isPositivo ? colors.positive : colors.negative;

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.positiveSoft,
                borderRadius: AppRadius.sheetTop,
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: AppRadius.xsAll,
                              ),
                              child: AppIcon(
                                AppIcons.trendingUp,
                                size: 12,
                                color: colors.positive,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Ganhos Brutos',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.onPositiveSoft,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: AppRadius.lgAll,
                        ),
                        child: isLoading
                            ? const FilteredDataLoadingLine(
                                width: 58,
                                height: 10,
                              )
                            : Text(
                                '$viagens corridas',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: isLoading
                            ? const FilteredDataLoadingLine(
                                width: 170,
                                height: 26,
                              )
                            : FittedBox(
                                alignment: Alignment.centerLeft,
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _formatCurrencyPtBr(ganhos),
                                  maxLines: 1,
                                  style: textTheme.headlineLarge?.copyWith(
                                    color: colors.textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                      ),
                      if (ganhos > 0 && !isLoading)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Margem',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.textSecondary,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${margem.toStringAsFixed(1)}%',
                                style: textTheme.labelMedium?.copyWith(
                                  color: mainColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: controller.toggleOperationalCostBreakdown,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.lg),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TopSummaryMetric(
                        icon: isPositivo ? AppIcons.savings : AppIcons.moneyOff,
                        iconColor: mainColor,
                        title: 'Lucro Líquido',
                        value: _formatCurrencyPtBr(lucro),
                        valueColor: mainColor,
                        isLoading: isLoading,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: colors.borderSubtle,
                    ),
                    Expanded(
                      child: _TopSummaryMetric(
                        icon: AppIcons.trendingDown,
                        iconColor: colors.negative,
                        title: 'Custos Totais',
                        value: _formatCurrencyPtBr(custos),
                        isLoading: isLoading,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: summary.isCostBreakdownExpanded ? 0.5 : 0,
                      duration: AppMotion.normal,
                      child: AppIcon(
                        AppIcons.keyboardArrowDown,
                        color: colors.textSecondary,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _OperationalCostDetails(controller: controller),
              crossFadeState: summary.isCostBreakdownExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: AppMotion.normal,
            ),
          ],
        );
      }),
    );
  }
}

class _OperationalCostDetails extends StatelessWidget {
  const _OperationalCostDetails({required this.controller});

  final JourneyController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final breakdown = controller.operationalCostBreakdownData;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: colors.borderSubtle, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              AppIcon(AppIcons.receipt, size: 14, color: colors.textSecondary),
              const SizedBox(width: 6),
              Text(
                'Detalhamento dos Custos',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CostDetailGroupCard(
            title: 'Custos Variáveis',
            totalCents: breakdown.variableCostsCents,
            items: breakdown.variableItems,
            accentColor: colors.onWarningSoft,
            softColor: colors.warningSoft,
            icon: AppIcons.fuel,
          ),
          const SizedBox(height: 12),
          _CostDetailGroupCard(
            title: 'Custos Fixos',
            totalCents: breakdown.fixedCostsCents,
            items: breakdown.fixedItems,
            accentColor: colors.onNegativeSoft,
            softColor: colors.negativeSoft,
            icon: AppIcons.business,
          ),
        ],
      ),
    );
  }
}

class _CostDetailRow extends StatelessWidget {
  const _CostDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: textTheme.labelMedium?.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _TopSummaryMetric extends StatelessWidget {
  const _TopSummaryMetric({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.isLoading,
    this.valueColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final bool isLoading;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(icon, color: iconColor, size: 11),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        if (isLoading)
          const FilteredDataLoadingLine(width: 74, height: 13)
        else
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.labelMedium?.copyWith(
                color: valueColor ?? colors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
      ],
    );
  }
}

class _PaymentMethodsSectionBody extends StatelessWidget {
  const _PaymentMethodsSectionBody();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<JourneyController>();
    final colors = context.colors;

    return Obx(() {
      final state = controller.paymentMethodsSectionState;
      final isLoading = controller.isPeriodDataLoading.value;

      return AnimatedCrossFade(
        firstChild: const SizedBox.shrink(),
        secondChild: Column(
          children: [
            const SizedBox(height: 10),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _PaymentMethodSkeletonCard(width: 120),
                    SizedBox(height: 8),
                    _PaymentMethodSkeletonCard(width: 150),
                  ],
                ),
              )
            else if (state.items.isEmpty)
              const _PaymentMethodsEmptyState()
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: state.items
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _PaymentMethodCard(
                            item: item,
                            totalFinishedRides: state.totalFinishedRides,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            if (state.hasUnmappedRides) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  '${state.unmappedCount} corridas finalizadas sem forma de pagamento mapeada.',
                  style: context.appTextTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ],
        ),
        crossFadeState: state.isExpanded
            ? CrossFadeState.showSecond
            : CrossFadeState.showFirst,
        duration: AppMotion.normal,
      );
    });
  }
}

class _PaymentMethodSkeletonCard extends StatelessWidget {
  const _PaymentMethodSkeletonCard({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          const FilteredDataLoadingLine(width: 34, height: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilteredDataLoadingLine(width: width, height: 13),
                const SizedBox(height: 6),
                const FilteredDataLoadingLine(width: 72, height: 11),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const FilteredDataLoadingLine(width: 48, height: 26),
        ],
      ),
    );
  }
}

class _PaymentMethodsEmptyState extends StatelessWidget {
  const _PaymentMethodsEmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Text(
        'Nenhuma corrida finalizada com forma de pagamento encontrada neste periodo.',
        style: context.appTextTheme.bodySmall?.copyWith(
          color: colors.textSecondary,
          fontSize: 12,
          height: 1.35,
        ),
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.item,
    required this.totalFinishedRides,
  });

  final PaymentMethodSummaryItem item;
  final int totalFinishedRides;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final metadata = _paymentMethodMetadata(item.code, colors);
    final percentage = totalFinishedRides > 0
        ? (item.count / totalFinishedRides) * 100
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: metadata.softColor,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: metadata.color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(metadata.icon, color: metadata.color, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metadata.label,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.count} corridas',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              '${percentage.toStringAsFixed(1)}%',
              style: textTheme.labelMedium?.copyWith(
                color: metadata.color,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

({String label, IconData icon, Color color, Color softColor})
_paymentMethodMetadata(String code, AppColorTokens colors) {
  switch (code) {
    case 'CARD':
      return (
        label: 'Cartao',
        icon: AppIcons.creditCard,
        color: colors.primary,
        softColor: colors.surfaceMuted,
      );
    case 'CASH':
      return (
        label: 'Dinheiro',
        icon: AppIcons.payments,
        color: colors.onPositiveSoft,
        softColor: colors.positiveSoft,
      );
    case 'PIX':
      return (
        label: 'Pix',
        icon: AppIcons.pix,
        color: colors.onTealSoft,
        softColor: colors.tealSoft,
      );
    case 'VOUCHER':
      return (
        label: 'Voucher',
        icon: AppIcons.ticket,
        color: colors.onWarningSoft,
        softColor: colors.warningSoft,
      );
    default:
      return (
        label: code,
        icon: AppIcons.wallet,
        color: colors.primary,
        softColor: colors.surfaceMuted,
      );
  }
}

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: colors.negativeSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.negative.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: _opacity.value,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colors.negative,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                'AO VIVO',
                style: context.appTextTheme.labelSmall?.copyWith(
                  color: colors.onNegativeSoft,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.35,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

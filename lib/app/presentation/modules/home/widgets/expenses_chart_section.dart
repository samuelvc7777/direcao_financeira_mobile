import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../home_controller.dart';
import '../home_expense_chart_item.dart';
import 'home_design.dart';
import 'finance_tour.dart';

List<Color> _chartPalette(AppColorTokens colors) => [
  colors.negative,
  colors.warning,
  colors.teal,
  colors.purple,
];

class ExpensesChartSection extends GetView<HomeController> {
  const ExpensesChartSection({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    final palette = _chartPalette(colors);
    return Obx(() {
      final expenses = controller.gastosPorCategoria.toList();
      final month = DateFormat.MMMM(
        'pt_BR',
      ).format(controller.selectedMonth.value);
      final capitalizedMonth = month[0].toUpperCase() + month.substring(1);
      final visible = controller.isBalanceVisible.value;
      final categoryCount = expenses.length == 1
          ? '1 categoria'
          : '${expenses.length} categorias';
      return Container(
        padding: AppSpacing.cardInsets,
        decoration: design.panel(
          radius: AppRadius.md,
          color: colors.surfaceSubtle,
        ),
        child: Column(
          spacing: AppSpacing.lg,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gastos por categoria',
                        key: FinanceTourScope.maybeOf(
                          context,
                        )?.targets.expenses,
                        style: design.heading,
                      ),
                      Text(
                        'Distribuição das saídas em $capitalizedMonth',
                        style: design.body,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: design.panel(
                    radius: AppRadius.pill,
                    color: colors.negativeSoft,
                    outlined: false,
                  ),
                  child: Text(
                    categoryCount,
                    style: design.badge.copyWith(color: colors.onNegativeSoft),
                  ),
                ),
              ],
            ),
            if (expenses.isEmpty)
              Text('Nenhum gasto no período.', style: design.body)
            else ...[
              Semantics(
                image: true,
                label: 'Distribuição de gastos por categoria',
                child: SizedBox.square(
                  dimension: 208,
                  child: CustomPaint(
                    painter: _DonutPainter(
                      expenses,
                      palette,
                      colors.surfaceMuted,
                      colors.borderSubtle,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 116,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Total de saídas',
                              textAlign: TextAlign.center,
                              style: design.body,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                design.money(controller.totalSaidas, visible),
                                style: design.heading,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                spacing: AppSpacing.sm,
                children: [
                  for (final (index, expense) in expenses.indexed)
                    _ExpenseLegendRow(
                      expense: expense,
                      money: design.money(expense.amount, visible),
                      color: palette[index % palette.length],
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _ExpenseLegendRow extends StatelessWidget {
  const _ExpenseLegendRow({
    required this.expense,
    required this.money,
    required this.color,
  });

  final HomeExpenseChartItem expense;
  final String money;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    final icon = switch (expense.categoryLabel.trim().toLowerCase()) {
      'combustível' || 'combustivel' => AppIcons.fuel,
      'manutenção' || 'manutencao' => AppIcons.build,
      'alimentação' || 'alimentacao' => AppIcons.restaurant,
      _ => AppIcons.category,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: design.panel(
        radius: AppRadius.sm,
        color: colors.surface,
        outlined: false,
      ),
      child: Column(
        spacing: AppSpacing.xs + 2,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              homeIcon(
                icon,
                color.withValues(alpha: 0.14),
                color,
                size: 28,
                iconSize: AppIconSize.sm,
                radius: AppRadius.xs,
              ),
              Expanded(
                child: Text(
                  expense.categoryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: design.label,
                ),
              ),
              Flexible(
                child: Text(
                  money,
                  textAlign: TextAlign.end,
                  style: design.label,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: design.panel(
                  radius: AppRadius.pill,
                  color: color.withValues(alpha: 0.14),
                  outlined: false,
                ),
                child: Text(
                  '${expense.percentage.toStringAsFixed(0)}%',
                  style: design.badge.copyWith(color: color),
                ),
              ),
            ],
          ),
          LinearProgressIndicator(
            value: (expense.percentage / 100).clamp(0.0, 1.0),
            minHeight: 6,
            color: color,
            backgroundColor: colors.surfaceMuted,
            borderRadius: AppRadius.pillAll,
            stopIndicatorRadius: 0,
            trackGap: 0,
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.expenses, this.palette, this.track, this.outline);

  final List<HomeExpenseChartItem> expenses;
  final List<Color> palette;
  final Color track;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final scale = size.shortestSide / 140;
    final radius = scale * 54;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = scale;
    canvas.drawCircle(center, scale * 41, paint..color = outline);
    paint.strokeWidth = scale * 13;
    canvas.drawCircle(center, radius, paint..color = track);

    final bounds = Rect.fromCircle(center: center, radius: radius);
    final gap = expenses.length == 1 ? 0.0 : .4 * math.pi / expenses.length;
    paint.strokeCap = StrokeCap.butt;
    var start = -math.pi / 2;
    for (final (index, expense) in expenses.indexed) {
      final sweep = 2 * math.pi * expense.percentage / 100;
      if (sweep <= 0) continue;
      final segmentGap = math.min(gap, sweep * .5);
      canvas.drawArc(
        bounds,
        start,
        sweep - segmentGap,
        false,
        paint..color = palette[index % palette.length],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.track != track ||
      oldDelegate.outline != outline ||
      oldDelegate.palette != palette ||
      oldDelegate.expenses != expenses;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../home_controller.dart';
import '../home_expense_chart_item.dart';
import 'home_design.dart';

const _chartColors = [
  HomeDesign.rose,
  HomeDesign.amber,
  HomeDesign.cyan,
  HomeDesign.violet,
];

Color _chartColor(int index) => _chartColors[index % _chartColors.length];

class ExpensesChartSection extends GetView<HomeController> {
  const ExpensesChartSection({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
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
        padding: const EdgeInsets.all(17),
        decoration: design.panel(radius: 20),
        child: Column(
          spacing: 16,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gastos por categoria', style: design.heading),
                      Text(
                        'Distribuição das saídas em $capitalizedMonth',
                        style: design.body,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: design.panel(
                    radius: 99,
                    color: design.error.withValues(
                      alpha: design.dark ? .5 : .6,
                    ),
                    outlined: false,
                  ),
                  child: Text(
                    categoryCount,
                    style: design.badge.copyWith(color: design.onError),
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
                      (design.dark ? design.high : design.container).withValues(
                        alpha: .6,
                      ),
                      design.outline.withValues(alpha: .5),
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
                spacing: 8,
                children: [
                  for (final (index, expense) in expenses.indexed)
                    _ExpenseLegendRow(
                      expense: expense,
                      money: design.money(expense.amount, visible),
                      index: index,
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
    required this.index,
  });

  final HomeExpenseChartItem expense;
  final String money;
  final int index;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final color = _chartColor(index);
    final percentInk = switch (color) {
      HomeDesign.rose => design.tone(0xffbc0b3b, 0xffffb2b7),
      HomeDesign.amber => design.tone(0xff855300, 0xffffb95f),
      HomeDesign.cyan => design.tone(0xff00687a, 0xff4cd7f6),
      _ => design.tone(0xff5516be, 0xffd0bcff),
    };
    final icon = switch (expense.categoryLabel.trim().toLowerCase()) {
      'combustível' || 'combustivel' => Icons.local_gas_station_outlined,
      'manutenção' || 'manutencao' => Icons.build_outlined,
      'alimentação' || 'alimentacao' => Icons.restaurant,
      _ => Icons.category_outlined,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: design.panel(
        color: (design.dark ? design.high : design.low).withValues(
          alpha: design.dark ? .5 : .7,
        ),
        outlined: false,
      ),
      child: Column(
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              homeIcon(
                icon,
                color.withValues(alpha: .15),
                color,
                size: 28,
                iconSize: 16,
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: design.panel(
                  radius: 99,
                  color: color.withValues(alpha: .15),
                  outlined: false,
                ),
                child: Text(
                  '${expense.percentage.toStringAsFixed(0)}%',
                  style: design.badge.copyWith(color: percentInk),
                ),
              ),
            ],
          ),
          LinearProgressIndicator(
            value: (expense.percentage / 100).clamp(0.0, 1.0),
            minHeight: 6,
            color: color,
            backgroundColor: design.container,
            borderRadius: BorderRadius.circular(99),
            stopIndicatorRadius: 0,
            trackGap: 0,
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.expenses, this.track, this.outline);

  final List<HomeExpenseChartItem> expenses;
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
    paint.strokeCap = StrokeCap.round;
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
        paint..color = _chartColor(index),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.track != track ||
      oldDelegate.outline != outline ||
      oldDelegate.expenses != expenses;
}

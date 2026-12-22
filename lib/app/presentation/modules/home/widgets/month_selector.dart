import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../home_controller.dart';
import 'home_design.dart';

class MonthSelector extends GetView<HomeController> {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Obx(() {
      final month = DateFormat(
        "MMMM 'de' y",
        'pt_BR',
      ).format(controller.selectedMonth.value);
      final loading =
          controller.isLoading.value || controller.isMonthDataLoading.value;
      return Container(
        decoration: design.panel(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            _arrow(
              Icons.chevron_left,
              'Mês anterior',
              design,
              loading ? null : controller.previousMonth,
            ),
            Expanded(
              child: Text(
                month[0].toUpperCase() + month.substring(1),
                textAlign: TextAlign.center,
                style: design.labelLarge,
              ),
            ),
            _arrow(
              Icons.chevron_right,
              'Próximo mês',
              design,
              loading ? null : controller.nextMonth,
            ),
          ],
        ),
      );
    });
  }

  Widget _arrow(
    IconData icon,
    String label,
    HomeDesign design,
    VoidCallback? onPressed,
  ) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    padding: EdgeInsets.zero,
    visualDensity: VisualDensity.standard,
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      fixedSize: const Size(40, 40),
      minimumSize: const Size(40, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: Icon(icon, size: 20, color: design.muted),
  );
}

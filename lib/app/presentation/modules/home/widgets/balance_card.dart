import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../home_controller.dart';
import 'home_design.dart';

class BalanceCard extends GetView<HomeController> {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Obx(() {
      final visible = controller.isBalanceVisible.value;
      if (controller.isMonthDataLoading.value) {
        return const HomeBalanceSkeleton();
      }
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: design.panel(
          radius: 20,
          color: HomeDesign.blue,
          outlined: false,
          shadow: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Saldo atual',
                        style: design.label.copyWith(
                          color: const Color(0xe6ffffff),
                        ),
                      ),
                      Text(
                        design.money(controller.saldoTotal, visible),
                        style: design.style(
                          32,
                          38,
                          weight: FontWeight.w700,
                          color: Colors.white,
                          spacing: -.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: visible ? 'Ocultar valores' : 'Mostrar valores',
                  onPressed: controller.toggleBalanceVisibility,
                  icon: Icon(
                    visible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                  ),
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0x26ffffff),
                    fixedSize: const Size(40, 40),
                    minimumSize: const Size(40, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0x33ffffff))),
              ),
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _flow(
                      design,
                      'Entradas',
                      controller.entradas,
                      visible,
                      HomeDesign.green,
                      Icons.arrow_downward,
                    ),
                  ),
                  Expanded(
                    child: _flow(
                      design,
                      'Saídas',
                      controller.saidas,
                      visible,
                      HomeDesign.rose,
                      Icons.arrow_upward,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _flow(
    HomeDesign design,
    String label,
    num value,
    bool visible,
    Color color,
    IconData icon,
  ) => Row(
    spacing: 8,
    children: [
      homeIcon(
        icon,
        color.withValues(alpha: .2),
        color,
        size: 36,
        iconSize: 18,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: design.body.copyWith(color: const Color(0xd9ffffff)),
            ),
            Text(
              design.money(value, visible),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: design.labelLarge.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    ],
  );
}

class HomeBalanceSkeleton extends StatelessWidget {
  const HomeBalanceSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final placeholder = design.tone(0xffe3e1eb, 0xff33343c);
    return Semantics(
      label: 'Carregando dados financeiros',
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: design.panel(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _block(112, 16, 8, placeholder),
                _block(64, 16, 8, placeholder),
              ],
            ),
            _block(176, 32, 8, placeholder),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _block(
                      null,
                      56,
                      16,
                      design.dark ? design.high : design.container,
                    ),
                  ),
                  Expanded(
                    child: _block(
                      null,
                      56,
                      16,
                      design.dark ? design.high : design.container,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block(double? width, double height, double radius, Color color) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

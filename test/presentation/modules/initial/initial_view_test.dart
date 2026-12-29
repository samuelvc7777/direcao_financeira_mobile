import 'package:direcao_financeira_mobile/app/core/theme/app_icons.dart';
import 'package:direcao_financeira_mobile/app/presentation/widgets/custom_bottom_nav_bar.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/initial/initial_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/initial/initial_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tabs extends GetxController implements InitialController {
  @override
  RxInt currentIndex = 0.obs;
  @override
  final visitedIndexes = <int>{}.obs;
  @override
  void changeTab(int index) => currentIndex.value = index;
  @override
  bool isTabLoaded(int index) => false;
}

void main() {
  testWidgets('mantém a barra inferior e a aba ativa em tablet e celular', (
    tester,
  ) async {
    addTearDown(Get.reset);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    Get.put<InitialController>(_Tabs());
    tester.view.physicalSize = const Size(600, 960);
    await tester.pumpWidget(const MaterialApp(home: InitialView()));
    final bar = find.byType(CustomBottomNavBar);
    expect(bar, findsOneWidget);
    await tester.tap(find.text('Jornada'));
    await tester.pumpAndSettle();
    final stack = tester.element(find.byType(IndexedStack));
    for (final size in const [
      Size(1280, 800),
      Size(480, 800),
      Size(800, 390),
      Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsNothing);
      expect(bar, findsOneWidget);
      expect(tester.getBottomLeft(bar).dy, size.height);
      expect(tester.widget<CustomBottomNavBar>(bar).currentIndex, 2);
      expect(tester.element(find.byType(IndexedStack)), same(stack));
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
    }
  });

  testWidgets('bottom navigation permanece livre para troca de abas', (
    tester,
  ) async {
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              bottomNavigationBar: CustomBottomNavBar(
                currentIndex: selectedIndex,
                onTap: (index) => setState(() => selectedIndex = index),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.byIcon(AppIcons.transactions).last);
    await tester.pumpAndSettle();

    expect(selectedIndex, 1);
  });
}

import 'package:direcao_financeira_mobile/app/core/theme/app_theme.dart';
import 'package:direcao_financeira_mobile/app/presentation/widgets/premium_access_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('renderiza selo, titulo, beneficios e CTA', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: PremiumAccessBanner(onViewSubscription: () {})),
      ),
    );

    expect(find.text('PREMIUM'), findsOneWidget);
    expect(find.text('7 dias grátis'), findsOneWidget);
    expect(find.text('Escolha seu plano'), findsOneWidget);
    expect(find.text('Mensal'), findsOneWidget);
    expect(find.text('Anual'), findsOneWidget);
    expect(find.text('COMEÇAR TESTE GRÁTIS'), findsOneWidget);
    expect(find.text('Ver planos'), findsOneWidget);
  });

  testWidgets('renderiza sem overflow em largura compacta', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var opened = false;
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: PremiumAccessBanner(onViewSubscription: () => opened = true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final plans = find.text('Ver planos');
    await tester.ensureVisible(plans);
    await tester.pumpAndSettle();
    await tester.tap(plans);
    await tester.pump();
    expect(opened, isTrue);
  });
}

import 'package:direcao_financeira_mobile/app/core/theme/app_theme.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/journey/widgets/journey_tour_overlay.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/journey/widgets/journey_tour_targets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _fakeMascot(BuildContext context, dynamic controller) {
  return const ColoredBox(
    key: ValueKey('fake-mascot-rive'),
    color: Colors.amber,
  );
}

Future<void> _settleStep(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets(
    'tour guiado com mascote Rive permite avançar livremente sem clique obrigatório',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final targets = JourneyTourTargets();
      final steps = buildJourneyTourSteps(targets);
      final selectedTabs = <int>[];
      var completed = false;
      var openedFinance = false;
      var skipped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Stack(
            children: [
              Scaffold(
                appBar: AppBar(
                  title: const Text('Jornada'),
                  actions: [
                    IconButton(
                      key: targets.helpButton,
                      onPressed: () {},
                      icon: const Icon(Icons.help),
                    ),
                  ],
                ),
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      Container(key: targets.tabsBar, height: 48),
                      Container(key: targets.shiftHeader, height: 56),
                      Container(key: targets.startShiftButton, height: 48),
                      // manualShiftButton intencionalmente ausente para testar skip de opcional.
                      Container(key: targets.trafficLightToggle, height: 56),
                      Container(key: targets.assistantToggle, height: 56),
                      Container(
                        key: targets.trafficLightSettingsButton,
                        height: 56,
                      ),
                      Container(key: targets.costsSettingsButton, height: 56),
                      Container(key: targets.recordingToggle, height: 56),
                      Container(key: targets.recentHistoryHeader, height: 40),
                      Container(key: targets.ridesFiltersBar, height: 48),
                      Container(key: targets.importRideFab, height: 48),
                      Container(key: targets.recordingsFiltersBar, height: 48),
                    ],
                  ),
                ),
              ),
              JourneyTourOverlay(
                steps: steps,
                isReplay: false,
                onSelectTab: selectedTabs.add,
                onComplete: () => completed = true,
                onConfigureFinance: () => openedFinance = true,
                onSkip: () => skipped = true,
                mascotSceneBuilderOverride: _fakeMascot,
              ),
            ],
          ),
        ),
      );
      await _settleStep(tester);

      expect(find.byKey(const ValueKey('fake-mascot-rive')), findsOneWidget);
      expect(find.text('Essa é a sua tela de trabalho'), findsOneWidget);
      await tester.tap(find.text('Começar tour'));
      await _settleStep(tester);

      for (var i = 0; i < 20; i++) {
        if (find.text('Começar a trabalhar').evaluate().isNotEmpty) {
          break;
        }
        await tester.tap(find.text('Próximo'));
        await _settleStep(tester);
      }

      expect(find.text('Você já conhece sua Jornada!'), findsOneWidget);
      expect(find.text('Começar a trabalhar'), findsOneWidget);
      expect(find.text('Configurar minhas finanças'), findsOneWidget);
      expect(selectedTabs, containsAllInOrder([0, 1, 2, 0]));
      expect(skipped, isFalse);
      expect(openedFinance, isFalse);

      await tester.tap(find.text('Começar a trabalhar'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(completed, isTrue);
    },
  );

  testWidgets('modo replay mostra apenas Entendi no último passo', (
    tester,
  ) async {
    final targets = JourneyTourTargets();
    final steps = [
      buildJourneyTourSteps(targets).first,
      buildJourneyTourSteps(targets).last,
    ];
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Stack(
          children: [
            const Scaffold(body: SizedBox.shrink()),
            JourneyTourOverlay(
              steps: steps,
              isReplay: true,
              onSelectTab: (_) {},
              onComplete: () => completed = true,
              onConfigureFinance: () {},
              onSkip: () {},
              mascotSceneBuilderOverride: _fakeMascot,
            ),
          ],
        ),
      ),
    );
    await _settleStep(tester);

    await tester.tap(find.text('Começar tour'));
    await _settleStep(tester);

    expect(find.text('Entendi'), findsOneWidget);
    expect(find.text('Configurar minhas finanças'), findsNothing);

    await tester.tap(find.text('Entendi'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(completed, isTrue);
  });

  testWidgets('renderiza mascote em tela compacta 320x568 sem overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final targets = JourneyTourTargets();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Stack(
          children: [
            Scaffold(
              body: Column(
                children: [Container(key: targets.tabsBar, height: 48)],
              ),
            ),
            JourneyTourOverlay(
              steps: buildJourneyTourSteps(targets),
              isReplay: false,
              onSelectTab: (_) {},
              onComplete: () {},
              onConfigureFinance: () {},
              onSkip: () {},
              mascotSceneBuilderOverride: _fakeMascot,
            ),
          ],
        ),
      ),
    );
    await _settleStep(tester);

    await tester.tap(find.text('Começar tour'));
    await _settleStep(tester);

    expect(find.byKey(const ValueKey('fake-mascot-rive')), findsOneWidget);
    expect(find.text('Três abas para organizar tudo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

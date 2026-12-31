import 'package:direcao_financeira_mobile/app/domain/usecases/costs_gains_settings_use_cases.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/costs_gains_wizard/costs_gains_wizard_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/costs_gains_wizard/costs_gains_wizard_binding.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/costs_gains_wizard/costs_gains_wizard_view.dart';
import 'package:get_storage/get_storage.dart';
import 'package:direcao_financeira_mobile/app/data/models/costs_gains_settings_model.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/costs_gains_settings/costs_gains_draft.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/work_onboarding_view.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/accessibility_service.dart';
import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/core/session/user_cache.dart';
import 'package:direcao_financeira_mobile/app/core/theme/app_icons.dart';
import 'package:direcao_financeira_mobile/app/core/theme/app_theme.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/onboarding_progress_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/subscription_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/user_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_onboarding_repository.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/onboarding_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/onboarding_view.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/widgets/onboarding_progress_indicator.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/widgets/onboarding_rive_scene.dart';
import 'package:direcao_financeira_mobile/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../../support/test_entities.dart';

class _FakeUserCache implements UserCache {
  _FakeUserCache({this.user});

  UserEntity? user;

  @override
  Future<void> clearUser() async {
    user = null;
  }

  @override
  UserEntity? getUser() => user;

  @override
  Future<void> saveUser(UserEntity user) async {
    this.user = user;
  }

  @override
  Future<void> syncUserSubscription({
    SubscriptionEntity? activeSubscription,
    List<SubscriptionEntity>? subscriptions,
  }) async {}
}

class _FakeOnboardingRepository implements IOnboardingRepository {
  _FakeOnboardingRepository({this.storedProgress});

  OnboardingProgressEntity? storedProgress;
  final List<OnboardingProgressEntity> savedHistory = [];

  @override
  Future<Either<Failure, OnboardingProgressEntity?>> getProgress(
    int userId,
  ) async {
    return Right(storedProgress);
  }

  @override
  OnboardingProgressEntity? getProgressSync(int userId) => storedProgress;

  @override
  Future<Either<Failure, OnboardingProgressEntity>> saveProgress(
    OnboardingProgressEntity progress,
  ) async {
    storedProgress = progress;
    savedHistory.add(progress);
    return Right(progress);
  }
}

Widget _fakeRiveSceneBuilder(
  BuildContext context,
  OnboardingRivePlaybackController playbackController,
) {
  return const SizedBox.expand(key: ValueKey('fake-rive-scene'));
}

class _SaveCosts extends Fake implements SaveCostsGainsSettingsUseCase {
  CostsGainsSettingsEntity? saved;
  @override
  Future<Either<Failure, CostsGainsSettingsEntity>> call(
    CostsGainsSettingsEntity entity,
  ) async {
    saved = entity;
    return Right(entity);
  }
}

class _Storage extends Fake implements GetStorage {
  final List<String> removedKeys = [];

  @override
  Future<void> write(String key, dynamic value) async {
    expect(key, 'work_setup_7');
  }

  @override
  Future<void> remove(String key) async {
    removedKeys.add(key);
  }

  @override
  T? read<T>(String key) => key == 'work_setup_7'
      ? CostsGainsSettingsModel.fromEntity(
              CostsGainsDraft.defaults().toEntity(userId: 7),
            ).toMap()
            as T
      : null;
}

class _Permission extends Fake implements AccessibilityService {
  @override
  final isServiceEnabled = false.obs;
  @override
  Future<void> syncSettingsWithNative() async {}
}

void main() {
  test('retoma etapas da trilha real e migra checkpoints antigos para tour', () {
    final legacy = OnboardingProgressEntity.initialForNewUser(
      7,
    ).selectPrimaryArea(OnboardingArea.work);
    expect(legacy.pendingWorkStage, isNull);

    for (final stage in WorkStage.values) {
      final saved = stage.apply(legacy);
      expect(
        OnboardingProgressEntity.fromJson(saved.toJson()).pendingWorkStage,
        stage,
      );
    }

    for (final oldCheckpoint in [
      'work_demo_start',
      'work_demo_pause',
      'work_demo_resume',
      'work_demo_offer',
      'work_demo_ride',
      'work_demo_finish',
    ]) {
      final migrated = legacy.copyWith(lastStep: oldCheckpoint);
      expect(migrated.pendingWorkStage, WorkStage.tour);
    }

    final completed = WorkStage.completeWork(legacy);
    expect(completed.isWorkCompleted, isTrue);
    expect(completed.pendingWorkStage, isNull);
    expect(completed.financeTrackStatus, OnboardingTrackStatus.notStarted);
  });

  testWidgets(
    'após salvar custos e ganhos navega direto para a tela real de Jornada com tour',
    (tester) async {
      final repository = _FakeOnboardingRepository(
        storedProgress: WorkStage.setup.apply(
          OnboardingProgressEntity.initialForNewUser(
            7,
          ).selectPrimaryArea(OnboardingArea.work),
        ),
      );
      final storage = _Storage();
      final save = _SaveCosts();
      Object? capturedArguments;

      Get.put<IOnboardingRepository>(repository);
      Get.put<UserCache>(_FakeUserCache(user: buildUser(id: 7)));
      Get.put<GetStorage>(storage);
      Get.put<AccessibilityService>(_Permission());
      Get.put<SaveCostsGainsSettingsUseCase>(save);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          home: const WorkOnboardingView(),
          getPages: [
            GetPage(
              name: AppRoutes.costsGainsWizard,
              page: () => const CostsGainsWizardView(),
              binding: CostsGainsWizardBinding(),
            ),
            GetPage(
              name: AppRoutes.initial,
              page: () {
                capturedArguments = Get.arguments;
                return const Scaffold(body: Text('JORNADA_REAL'));
              },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final wizard = Get.find<CostsGainsWizardController>();
      for (final step in CostsGainsWizardStep.values) {
        expect(wizard.activeStep, step);
        await wizard.continueOrFinish();
        await tester.pumpAndSettle();
      }

      expect(save.saved?.desiredMonthlyProfitCents, 400000);
      expect(storage.removedKeys, contains('work_setup_7'));
      expect(repository.storedProgress?.pendingWorkStage, WorkStage.tour);
      expect(find.text('JORNADA_REAL'), findsOneWidget);
      expect(
        capturedArguments,
        equals({'initialIndex': 2, 'startJourneyTour': true}),
      );
    },
  );

  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  OnboardingController createAndRegisterController({
    UserEntity? user,
    OnboardingProgressEntity? initialProgress,
    OnboardingNavigator? navigateOffAll,
  }) {
    final userCache = _FakeUserCache(user: user);
    final repository = _FakeOnboardingRepository(
      storedProgress: initialProgress,
    );
    final controller = OnboardingController(
      userCache: userCache,
      onboardingRepository: repository,
      navigateOffAll: navigateOffAll,
    );
    return Get.put<OnboardingController>(controller);
  }

  Widget buildOnboardingApp({
    ThemeData? theme,
    MediaQueryData Function(MediaQueryData current)? mediaQueryTransform,
    OnboardingSceneBuilder? sceneBuilderOverride = _fakeRiveSceneBuilder,
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: mediaQueryTransform == null
          ? null
          : (context, child) => MediaQuery(
              data: mediaQueryTransform(MediaQuery.of(context)),
              child: child!,
            ),
      home: OnboardingView(sceneBuilderOverride: sceneBuilderOverride),
    );
  }

  group('OnboardingView', () {
    testWidgets(
      '1. renderiza apresentação inicial com branding oficial, primeiro nome, título, indicador, Rever e Bora começar',
      (tester) async {
        createAndRegisterController(user: buildUser(name: 'Samuel Silva'));

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        expect(find.text('Direção Financeira'), findsOneWidget);
        expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);
        expect(find.text('Seu trabalho,\nsuas finanças.'), findsOneWidget);
        expect(find.byType(OnboardingProgressIndicator), findsOneWidget);
        expect(find.text('Rever'), findsOneWidget);
        expect(find.text('Bora começar'), findsOneWidget);
        expect(find.byKey(const ValueKey('fake-rive-scene')), findsOneWidget);
      },
    );

    testWidgets(
      '2. exibe fallback BEM-VINDO! quando o nome do usuário está vazio ou parece e-mail',
      (tester) async {
        createAndRegisterController(user: buildUser(name: '   '));

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        expect(find.text('BEM-VINDO!'), findsOneWidget);
        expect(find.textContaining('BEM-VINDO,'), findsNothing);

        Get.reset();
        createAndRegisterController(
          user: buildUser(name: 'samuel@example.com'),
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        expect(find.text('BEM-VINDO!'), findsOneWidget);
        expect(find.textContaining('BEM-VINDO,'), findsNothing);
      },
    );

    testWidgets(
      '3. transiciona suavemente pelos 3 momentos narrativos ao avançar o tempo da cena',
      (tester) async {
        final controller = createAndRegisterController(
          user: buildUser(name: 'Samuel'),
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);
        expect(find.text('Seu trabalho,\nsuas finanças.'), findsOneWidget);

        controller.handleElapsedChanged(controller.stage2StartSeconds + 0.1);
        await tester.pumpAndSettle();

        expect(find.text('CONTROLE DE TRABALHO'), findsOneWidget);
        expect(find.text('Quanto rendeu\nsua jornada?'), findsOneWidget);

        controller.handleElapsedChanged(controller.stage3StartSeconds + 0.1);
        await tester.pumpAndSettle();

        expect(find.text('GESTÃO FINANCEIRA'), findsOneWidget);
        expect(find.text('Do volante\nà carteira.'), findsOneWidget);
      },
    );

    testWidgets(
      '4. indicador de progresso reflete momento ativo e permite ir ao momento 2 ao tocar no segundo ponto',
      (tester) async {
        final controller = createAndRegisterController(
          user: buildUser(name: 'Samuel'),
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        final dot1 = find.bySemanticsLabel('Momento 1 de 3');
        final dot2 = find.bySemanticsLabel('Momento 2 de 3');
        final dot3 = find.bySemanticsLabel('Momento 3 de 3');

        expect(dot1, findsOneWidget);
        expect(dot2, findsOneWidget);
        expect(dot3, findsOneWidget);

        final initialContainers = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byType(OnboardingProgressIndicator),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .toList();
        expect(initialContainers, hasLength(3));
        expect(initialContainers[0].constraints?.maxWidth, 29);
        expect(initialContainers[1].constraints?.maxWidth, 8);
        expect(initialContainers[2].constraints?.maxWidth, 8);

        await tester.tap(dot2);
        await tester.pumpAndSettle();

        expect(controller.activeStage.value, 1);
        expect(find.text('CONTROLE DE TRABALHO'), findsOneWidget);
        expect(find.text('Quanto rendeu\nsua jornada?'), findsOneWidget);

        final updatedContainers = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byType(OnboardingProgressIndicator),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .toList();
        expect(updatedContainers[0].constraints?.maxWidth, 8);
        expect(updatedContainers[1].constraints?.maxWidth, 29);
        expect(updatedContainers[2].constraints?.maxWidth, 8);
      },
    );

    testWidgets(
      '5. botão Rever reinicia para o Momento 1 após atingir Momento 3',
      (tester) async {
        final controller = createAndRegisterController(
          user: buildUser(name: 'Samuel'),
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        controller.handleElapsedChanged(controller.stage3StartSeconds + 0.1);
        await tester.pumpAndSettle();
        expect(find.text('GESTÃO FINANCEIRA'), findsOneWidget);
        expect(controller.activeStage.value, 2);

        await tester.tap(find.text('Rever'));
        await tester.pumpAndSettle();

        expect(controller.activeStage.value, 0);
        expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);
        expect(find.text('Seu trabalho,\nsuas finanças.'), findsOneWidget);
      },
    );

    testWidgets(
      '6. Bora começar transiciona para seleção de área sem exibir Ambos',
      (tester) async {
        createAndRegisterController(user: buildUser(name: 'Samuel'));

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        expect(find.text('Voltar'), findsOneWidget);
        expect(find.text('Por onde você quer começar?'), findsOneWidget);
        expect(find.text('Controle de trabalho'), findsOneWidget);
        expect(find.text('Gestão financeira'), findsOneWidget);
        expect(
          find.text('Você pode configurar a outra área depois.'),
          findsOneWidget,
        );
        expect(find.textContaining('Ambos'), findsNothing);
      },
    );

    testWidgets('7. Voltar retorna suavemente para a apresentação inicial', (
      tester,
    ) async {
      createAndRegisterController(user: buildUser(name: 'Samuel'));

      await tester.pumpWidget(buildOnboardingApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bora começar'));
      await tester.pumpAndSettle();
      expect(find.text('Por onde você quer começar?'), findsOneWidget);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);
      expect(find.text('Seu trabalho,\nsuas finanças.'), findsOneWidget);
      expect(find.text('Rever'), findsOneWidget);
      expect(find.text('Bora começar'), findsOneWidget);
    });

    testWidgets(
      '8. tocar em Controle de trabalho navega para AppRoutes.workOnboarding',
      (tester) async {
        String? capturedRoute;
        Object? capturedArguments;

        createAndRegisterController(
          user: buildUser(name: 'Samuel'),
          navigateOffAll: (route, {arguments}) {
            capturedRoute = route;
            capturedArguments = arguments;
          },
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Controle de trabalho'));
        await tester.pumpAndSettle();

        expect(capturedRoute, AppRoutes.workOnboarding);
        expect(capturedArguments, isNull);
      },
    );

    testWidgets(
      '9. tocar em Gestão financeira navega para AppRoutes.initial com initialIndex 0',
      (tester) async {
        String? capturedRoute;
        Object? capturedArguments;

        createAndRegisterController(
          user: buildUser(name: 'Samuel'),
          navigateOffAll: (route, {arguments}) {
            capturedRoute = route;
            capturedArguments = arguments;
          },
        );

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Gestão financeira'));
        await tester.pumpAndSettle();

        expect(capturedRoute, AppRoutes.initial);
        expect(capturedArguments, {'initialIndex': 0});
      },
    );

    testWidgets('10. tema escuro renderiza sem exceções', (tester) async {
      createAndRegisterController(user: buildUser(name: 'Samuel'));

      await tester.pumpWidget(buildOnboardingApp(theme: AppTheme.dark));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);

      await tester.tap(find.text('Bora começar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Por onde você quer começar?'), findsOneWidget);
    });

    testWidgets(
      '11. tela compacta (320x568) renderiza boas-vindas e seleção sem overflow',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        createAndRegisterController(user: buildUser(name: 'Samuel'));

        await tester.pumpWidget(buildOnboardingApp());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Bora começar'), findsOneWidget);

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Controle de trabalho'), findsOneWidget);
        expect(find.text('Gestão financeira'), findsOneWidget);
      },
    );

    testWidgets(
      '12. escala de fonte grande (1.8x) renderiza boas-vindas e seleção sem overflow',
      (tester) async {
        createAndRegisterController(user: buildUser(name: 'Samuel'));

        await tester.pumpWidget(
          buildOnboardingApp(
            mediaQueryTransform: (current) =>
                current.copyWith(textScaler: const TextScaler.linear(1.8)),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Bora começar'), findsOneWidget);

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Por onde você quer começar?'), findsOneWidget);
        expect(find.text('Controle de trabalho'), findsOneWidget);
      },
    );

    testWidgets(
      '13. movimento reduzido renderiza de forma estável, permite trocar momentos e navegar',
      (tester) async {
        String? capturedRoute;
        Object? capturedArguments;

        final controller = createAndRegisterController(
          user: buildUser(name: 'Samuel'),
          navigateOffAll: (route, {arguments}) {
            capturedRoute = route;
            capturedArguments = arguments;
          },
        );

        await tester.pumpWidget(
          buildOnboardingApp(
            mediaQueryTransform: (current) =>
                current.copyWith(disableAnimations: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.isReducedMotion.value, isTrue);
        expect(find.text('BEM-VINDO, SAMUEL!'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Momento 2 de 3'));
        await tester.pumpAndSettle();

        expect(controller.activeStage.value, 1);
        expect(find.text('CONTROLE DE TRABALHO'), findsOneWidget);

        await tester.tap(find.text('Bora começar'));
        await tester.pumpAndSettle();

        expect(find.text('Por onde você quer começar?'), findsOneWidget);

        await tester.tap(find.text('Controle de trabalho'));
        await tester.pumpAndSettle();

        expect(capturedRoute, AppRoutes.workOnboarding);
        expect(capturedArguments, isNull);
      },
    );

    testWidgets(
      '14. OnboardingRiveScene exibe fallback visual sem erro técnico quando asset não existe',
      (tester) async {
        final playbackController = OnboardingRivePlaybackController();
        addTearDown(playbackController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 360,
                child: OnboardingRiveScene(
                  playbackController: playbackController,
                  onDurationResolved: (_) {},
                  onElapsedChanged: (_) {},
                  onCompleted: () {},
                  reduceMotion: false,
                  assetPath: 'assets/animations/missing.riv',
                ),
              ),
            ),
          ),
        );

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(tester.takeException(), isNull);
        expect(find.byType(ErrorWidget), findsNothing);
        expect(find.textContaining('Rive', findRichText: true), findsNothing);
        expect(find.textContaining('rive', findRichText: true), findsNothing);
        expect(find.byIcon(AppIcons.car), findsOneWidget);
        expect(find.byIcon(AppIcons.location), findsOneWidget);
        expect(find.byIcon(AppIcons.wallet), findsOneWidget);
      },
    );
  });
}

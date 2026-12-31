import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/core/session/user_cache.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/onboarding_progress_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/subscription_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/user_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_onboarding_repository.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/onboarding_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/onboarding/widgets/onboarding_rive_scene.dart';
import 'package:direcao_financeira_mobile/app/routes/app_pages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../../support/test_entities.dart';

class _FakeUserCache implements UserCache {
  UserEntity? user;
  bool throwOnGetUser = false;

  @override
  UserEntity? getUser() {
    if (throwOnGetUser) {
      throw StateError('erro ao ler cache');
    }
    return user;
  }

  @override
  Future<void> clearUser() async {
    user = null;
  }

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
  final Map<int, OnboardingProgressEntity> store = {};
  final List<OnboardingProgressEntity> savedHistory = [];
  Failure? saveFailure;
  Completer<void>? saveGate;

  @override
  Future<Either<Failure, OnboardingProgressEntity?>> getProgress(
    int userId,
  ) async {
    return Right(store[userId]);
  }

  @override
  OnboardingProgressEntity? getProgressSync(int userId) {
    return store[userId];
  }

  @override
  Future<Either<Failure, OnboardingProgressEntity>> saveProgress(
    OnboardingProgressEntity progress,
  ) async {
    if (saveGate != null) {
      await saveGate!.future;
    }
    if (saveFailure != null) {
      return Left(saveFailure!);
    }
    store[progress.userId] = progress;
    savedHistory.add(progress);
    return Right(progress);
  }
}

class _SpyPlaybackController extends OnboardingRivePlaybackController {
  int restartCalls = 0;
  final List<double> seekCalls = [];
  final List<bool> pausedCalls = [];
  final List<bool> reduceMotionCalls = [];

  @override
  void restart() {
    restartCalls++;
    super.restart();
  }

  @override
  void seekTo(double seconds) {
    seekCalls.add(seconds);
    super.seekTo(seconds);
  }

  @override
  void setPaused(bool paused) {
    pausedCalls.add(paused);
    super.setPaused(paused);
  }

  @override
  void setReduceMotion(bool reduceMotion) {
    reduceMotionCalls.add(reduceMotion);
    super.setReduceMotion(reduceMotion);
  }
}

class _RecordedNavigation {
  const _RecordedNavigation(this.route, this.arguments);

  final String route;
  final Object? arguments;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeUserCache userCache;
  late _FakeOnboardingRepository repository;
  late _SpyPlaybackController playbackController;
  late List<_RecordedNavigation> navigations;
  late OnboardingController controller;

  setUp(() {
    Get.testMode = true;
    userCache = _FakeUserCache();
    repository = _FakeOnboardingRepository();
    playbackController = _SpyPlaybackController();
    navigations = [];
    controller = OnboardingController(
      userCache: userCache,
      onboardingRepository: repository,
      playbackController: playbackController,
      navigateOffAll: (route, {arguments}) {
        navigations.add(_RecordedNavigation(route, arguments));
      },
    );
  });

  tearDown(Get.reset);

  test(
    'novo usuario com pending promove para inProgress, inicia em welcome e sauda pelo primeiro nome',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel Vitor');
      repository.store[1] = OnboardingProgressEntity.initialForNewUser(1);

      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(controller.welcomeEyebrow, 'BEM-VINDO, SAMUEL!');
      expect(
        controller.progress?.presentationStatus,
        OnboardingPresentationStatus.inProgress,
      );
      expect(
        repository.store[1]?.presentationStatus,
        OnboardingPresentationStatus.inProgress,
      );
    },
  );

  test(
    'usuario legado sem registro (null) inicia com seguranca em welcome sem erro',
    () {
      userCache.user = buildUser(id: 2, name: 'Maria');

      controller.onInit();

      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(controller.progress, isNull);
      expect(repository.savedHistory, isEmpty);
    },
  );

  test(
    'usuario que concluiu apresentacao mas nao escolheu area retoma direto em areaSelection',
    () {
      userCache.user = buildUser(id: 3, name: 'Carlos');
      repository.store[3] = const OnboardingProgressEntity(
        userId: 3,
        presentationStatus: OnboardingPresentationStatus.completed,
        primaryArea: null,
      );

      controller.onInit();

      expect(controller.currentStep.value, OnboardingScreenStep.areaSelection);
      expect(controller.isAreaSelection, isTrue);
    },
  );

  test(
    'usuario com nome vazio, null ou email exibe BEM-VINDO! sem expor null ou email',
    () {
      for (final rawName in ['', 'null', 'NULL', 'motorista@teste.com']) {
        userCache.user = buildUser(id: 4, name: rawName);
        controller.onInit();

        expect(controller.welcomeEyebrow, 'BEM-VINDO!');
        expect(
          controller.welcomeEyebrow.toLowerCase(),
          isNot(contains('null')),
        );
        expect(controller.welcomeEyebrow, isNot(contains('@')));
      }

      userCache.user = null;
      controller.onInit();
      expect(controller.welcomeEyebrow, 'BEM-VINDO!');
    },
  );

  test(
    'handleElapsedChanged mapeia tempos proporcionalmente em 8.0s e adapta apos handleDurationResolved(10.0)',
    () {
      controller.handleElapsedChanged(0.0);
      expect(controller.activeStage.value, 0);

      controller.handleElapsedChanged(3.35);
      expect(controller.activeStage.value, 1);

      controller.handleElapsedChanged(6.10);
      expect(controller.activeStage.value, 2);

      controller.handleDurationResolved(10.0);
      controller.handleElapsedChanged(0.0);
      expect(controller.activeStage.value, 0);

      // Em 10.0s, stage 2 inicia em 4.1875s e stage 3 em 7.625s.
      controller.handleElapsedChanged(3.35);
      expect(controller.activeStage.value, 0);

      controller.handleElapsedChanged(4.20);
      expect(controller.activeStage.value, 1);

      controller.handleElapsedChanged(7.65);
      expect(controller.activeStage.value, 2);
    },
  );

  test(
    'handleAnimationCompleted trava isCompleted true e stage 2 sem avancar automaticamente para areaSelection',
    () {
      controller.handleAnimationCompleted();

      expect(controller.isCompleted.value, isTrue);
      expect(controller.activeStage.value, 2);
      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
    },
  );

  test(
    'replayPresentation reseta stage para 0, isCompleted false e step para welcome',
    () {
      controller.handleAnimationCompleted();
      controller.goToAreaSelection();

      controller.replayPresentation();

      expect(controller.activeStage.value, 0);
      expect(controller.isCompleted.value, isFalse);
      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(playbackController.restartCalls, 1);
    },
  );

  test(
    'goToAreaSelection exibe oferta de assinatura antes de ir para escolha de area',
    () async {
      final events = <String>[];
      final gate = Completer<void>();
      final localController = OnboardingController(
        userCache: userCache,
        onboardingRepository: repository,
        navigateOffAll: (route, {arguments}) {},
        playbackController: playbackController,
        showSubscriptionOffer: () async {
          events.add('offer_opened');
          await gate.future;
          events.add('offer_closed');
        },
      );
      userCache.user = buildUser(id: 1, name: 'Samuel');
      localController.onInit();

      final future = localController.goToAreaSelection();
      expect(events, ['offer_opened']);
      expect(
        localController.currentStep.value,
        OnboardingScreenStep.welcome,
      );

      gate.complete();
      await future;

      expect(events, ['offer_opened', 'offer_closed']);
      expect(
        localController.currentStep.value,
        OnboardingScreenStep.areaSelection,
      );
    },
  );

  test(
    'goToAreaSelection persiste presentationStatus completed e move para areaSelection',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel');
      repository.store[1] = OnboardingProgressEntity.initialForNewUser(1);
      controller.onInit();
      await Future<void>.delayed(Duration.zero);

      controller.goToAreaSelection();
      await Future<void>.delayed(Duration.zero);

      expect(controller.currentStep.value, OnboardingScreenStep.areaSelection);
      expect(
        controller.progress?.presentationStatus,
        OnboardingPresentationStatus.completed,
      );
      expect(
        repository.store[1]?.presentationStatus,
        OnboardingPresentationStatus.completed,
      );
    },
  );

  test(
    'backToWelcome retorna para welcome e reseta stage para 0 ou mantem frame estatico em movimento reduzido',
    () {
      controller.handleAnimationCompleted();
      controller.goToAreaSelection();

      controller.backToWelcome();

      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(controller.activeStage.value, 0);
      expect(controller.isCompleted.value, isFalse);
      expect(playbackController.restartCalls, 1);

      controller.updateReduceMotion(true);
      controller.goToAreaSelection();
      final restartsBefore = playbackController.restartCalls;

      controller.backToWelcome();

      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(controller.activeStage.value, 0);
      expect(controller.isCompleted.value, isFalse);
      expect(playbackController.restartCalls, restartsBefore);
      expect(playbackController.pausedCalls.last, isTrue);
      expect(
        playbackController.seekCalls.last,
        controller.representativeSecondsForStage(0),
      );
    },
  );

  test(
    'selectArea(work) salva primaryArea work, workTrackStatus inProgress e abre a trilha de trabalho',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel');
      controller.onInit();

      await controller.selectArea(OnboardingArea.work);

      expect(repository.store[1]?.primaryArea, OnboardingArea.work);
      expect(
        repository.store[1]?.workTrackStatus,
        OnboardingTrackStatus.inProgress,
      );
      expect(navigations, hasLength(1));
      expect(navigations.single.route, AppRoutes.workOnboarding);
      expect(navigations.single.arguments, isNull);
    },
  );

  test(
    'selectArea(finance) salva primaryArea finance, financeTrackStatus inProgress e navega com initialIndex 0',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel');
      controller.onInit();

      await controller.selectArea(OnboardingArea.finance);

      expect(repository.store[1]?.primaryArea, OnboardingArea.finance);
      expect(
        repository.store[1]?.financeTrackStatus,
        OnboardingTrackStatus.inProgress,
      );
      expect(navigations, hasLength(1));
      expect(navigations.single.route, AppRoutes.initial);
      expect(navigations.single.arguments, {'initialIndex': 0});
    },
  );

  test(
    'chamada dupla em selectArea dispara navegacao apenas uma vez',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel');
      controller.onInit();
      repository.saveGate = Completer<void>();

      final firstCall = controller.selectArea(OnboardingArea.work);
      final secondCall = controller.selectArea(OnboardingArea.finance);
      repository.saveGate!.complete();

      await Future.wait([firstCall, secondCall]);

      expect(navigations, hasLength(1));
      expect(navigations.single.route, AppRoutes.workOnboarding);
      expect(navigations.single.arguments, isNull);
    },
  );

  test(
    'falha ao salvar progresso (DatabaseFailure) nao bloqueia e ainda navega',
    () async {
      userCache.user = buildUser(id: 1, name: 'Samuel');
      controller.onInit();
      repository.saveFailure = DatabaseFailure('erro ao persistir');

      await controller.selectArea(OnboardingArea.work);

      expect(navigations, hasLength(1));
      expect(navigations.single.route, AppRoutes.initial);
      expect(navigations.single.arguments, {'initialIndex': 2});
    },
  );

  test(
    'setAppPaused(true) e setAppPaused(false) preservam stage e step atuais',
    () {
      controller.handleElapsedChanged(4.0);
      expect(controller.activeStage.value, 1);

      controller.setAppPaused(true);
      expect(controller.activeStage.value, 1);
      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(playbackController.pausedCalls.last, isTrue);

      controller.setAppPaused(false);
      expect(controller.activeStage.value, 1);
      expect(controller.currentStep.value, OnboardingScreenStep.welcome);
      expect(playbackController.pausedCalls.last, isFalse);
    },
  );
}

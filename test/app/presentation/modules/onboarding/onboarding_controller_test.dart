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

      expect(controller.progress, isNull);
      expect(repository.savedHistory, isEmpty);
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
    },
  );

  test(
    'Começar conclui boas-vindas sem escolher área e exige assinatura uma única vez',
    () async {
      userCache.user = buildUser();
      controller.onInit();
      await Future.wait([controller.start(), controller.start()]);
      expect(repository.store[1]?.needsInitialOnboarding, isFalse);
      expect(repository.store[1]?.primaryArea, isNull);
      expect(navigations.single.route, AppRoutes.subscriptionRequired);
      expect(navigations.single.arguments, isNull);
    },
  );
  test(
    'setAppPaused(true) e setAppPaused(false) preservam stage e step atuais',
    () {
      controller.handleElapsedChanged(4.0);
      expect(controller.activeStage.value, 1);

      controller.setAppPaused(true);
      expect(controller.activeStage.value, 1);
      expect(playbackController.pausedCalls.last, isTrue);

      controller.setAppPaused(false);
      expect(controller.activeStage.value, 1);
      expect(playbackController.pausedCalls.last, isFalse);
    },
  );
}

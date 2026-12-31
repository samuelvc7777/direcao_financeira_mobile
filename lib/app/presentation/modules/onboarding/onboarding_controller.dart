import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/entities/user_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../../domain/services/onboarding_name_formatter.dart';
import '../../../domain/services/premium_access_policy.dart';
import '../../../routes/app_pages.dart';
import '../../widgets/premium_access_guard.dart';
import 'widgets/onboarding_rive_scene.dart';
import 'widgets/onboarding_welcome_content.dart';

enum OnboardingScreenStep { welcome, areaSelection }

typedef OnboardingNavigator = void Function(String route, {Object? arguments});
typedef OnboardingSubscriptionPresenter = Future<void> Function();

class OnboardingController extends GetxController {
  OnboardingController({
    required this.userCache,
    required this.onboardingRepository,
    OnboardingNavigator? navigateOffAll,
    OnboardingRivePlaybackController? playbackController,
    this.showSubscriptionOffer,
  }) : _navigateOffAll = navigateOffAll ?? _defaultNavigateOffAll,
       playbackController =
           playbackController ?? OnboardingRivePlaybackController();

  static const double _defaultDurationSeconds = 8.0;
  static const double _stage2Ratio = 3.35 / 8.0;
  static const double _stage3Ratio = 6.10 / 8.0;
  static const double _stableCarRatio = 0.22;

  static void _defaultNavigateOffAll(String route, {Object? arguments}) {
    Get.offAllNamed<void>(route, arguments: arguments);
  }

  final UserCache userCache;
  final IOnboardingRepository onboardingRepository;
  final OnboardingNavigator _navigateOffAll;
  final OnboardingRivePlaybackController playbackController;
  final OnboardingSubscriptionPresenter? showSubscriptionOffer;

  bool _isShowingSubscriptionOffer = false;

  final Rx<OnboardingScreenStep> currentStep = OnboardingScreenStep.welcome.obs;
  final RxInt activeStage = 0.obs;
  final RxBool isCompleted = false.obs;
  final RxBool isNavigating = false.obs;
  final RxBool isReducedMotion = false.obs;
  final RxDouble animationDurationSeconds = _defaultDurationSeconds.obs;

  UserEntity? _currentUser;
  OnboardingProgressEntity? _progress;
  bool _isAppPaused = false;
  bool _hasCompletedInitialMotionSync = false;

  UserEntity? get currentUser => _currentUser;
  OnboardingProgressEntity? get progress => _progress;

  String get welcomeEyebrow =>
      OnboardingNameFormatter.formatWelcomeEyebrow(_currentUser?.name);

  List<OnboardingNarrativeMoment> get moments => [
    OnboardingNarrativeMoment(
      eyebrow: welcomeEyebrow,
      title: 'Seu trabalho,\nsuas finanças.',
      description:
          'Acompanhe suas corridas e organize seu dinheiro em um só lugar.',
    ),
    const OnboardingNarrativeMoment(
      eyebrow: 'CONTROLE DE TRABALHO',
      title: 'Quanto rendeu\nsua jornada?',
      description:
          'Registre corridas, acompanhe os custos e veja quanto sobrou no fim do dia.',
    ),
    const OnboardingNarrativeMoment(
      eyebrow: 'GESTÃO FINANCEIRA',
      title: 'Do volante\nà carteira.',
      description:
          'Organize suas contas, acompanhe os gastos e planeje o próximo mês.',
    ),
  ];

  OnboardingNarrativeMoment get currentMoment =>
      moments[activeStage.value.clamp(0, moments.length - 1)];

  bool get isAreaSelection =>
      currentStep.value == OnboardingScreenStep.areaSelection;

  double get stage2StartSeconds =>
      animationDurationSeconds.value * _stage2Ratio;

  double get stage3StartSeconds =>
      animationDurationSeconds.value * _stage3Ratio;

  double get stableCarFrameSeconds =>
      animationDurationSeconds.value * _stableCarRatio;

  double representativeSecondsForStage(int stageIndex) {
    final duration = animationDurationSeconds.value;
    return switch (stageIndex) {
      0 => stableCarFrameSeconds,
      1 => (stage2StartSeconds + duration * 0.14).clamp(0.0, duration),
      _ => duration,
    };
  }

  int stageForElapsed(double elapsedSeconds) {
    if (elapsedSeconds < stage2StartSeconds) return 0;
    if (elapsedSeconds < stage3StartSeconds) return 1;
    return 2;
  }

  @override
  void onInit() {
    super.onInit();
    _loadInitialState();
  }

  void _loadInitialState() {
    try {
      _currentUser = userCache.getUser();
    } catch (error) {
      debugPrint(
        '[OnboardingController] Falha ao ler usuario em cache: $error',
      );
      _currentUser = null;
    }

    final userId = _currentUser?.id;
    if (userId == null || userId <= 0) {
      return;
    }

    final existing = onboardingRepository.getProgressSync(userId);
    _progress = existing;

    if (existing != null) {
      if (existing.isPresentationCompleted &&
          !existing.isAreaSelectionCompleted) {
        currentStep.value = OnboardingScreenStep.areaSelection;
        playbackController
          ..setPaused(true)
          ..seekTo(stableCarFrameSeconds);
      } else if (existing.presentationStatus ==
          OnboardingPresentationStatus.pending) {
        unawaited(_persistProgress(existing.markPresentationInProgress()));
      }
    }
  }

  void updateReduceMotion(bool reduceMotion) {
    final didChange =
        !_hasCompletedInitialMotionSync ||
        isReducedMotion.value != reduceMotion;
    _hasCompletedInitialMotionSync = true;
    isReducedMotion.value = reduceMotion;
    playbackController.setReduceMotion(reduceMotion);

    if (!didChange) return;

    if (reduceMotion) {
      playbackController.setPaused(true);
      final target = isAreaSelection
          ? stableCarFrameSeconds
          : representativeSecondsForStage(activeStage.value);
      playbackController.seekTo(target);
    } else if (!isAreaSelection && !isCompleted.value && !_isAppPaused) {
      playbackController.setPaused(false);
    }
  }

  void handleDurationResolved(double durationSeconds) {
    if (!durationSeconds.isFinite || durationSeconds <= 0) return;
    animationDurationSeconds.value = durationSeconds;
    if (isAreaSelection) {
      playbackController
        ..setPaused(true)
        ..seekTo(stableCarFrameSeconds);
    } else if (isReducedMotion.value) {
      playbackController
        ..setPaused(true)
        ..seekTo(representativeSecondsForStage(activeStage.value));
    }
  }

  void handleElapsedChanged(double elapsedSeconds) {
    if (isAreaSelection || isReducedMotion.value) return;
    final nextStage = stageForElapsed(elapsedSeconds);
    if (activeStage.value != nextStage) {
      activeStage.value = nextStage;
    }
  }

  void handleAnimationCompleted() {
    isCompleted.value = true;
    if (!isAreaSelection && activeStage.value != moments.length - 1) {
      activeStage.value = moments.length - 1;
    }
  }

  void setAppPaused(bool paused) {
    _isAppPaused = paused;
    if (paused) {
      playbackController.setPaused(true);
      return;
    }

    if (!isAreaSelection && !isCompleted.value && !isReducedMotion.value) {
      playbackController.setPaused(false);
    }
  }

  void selectStage(int index) {
    if (isNavigating.value || isAreaSelection) return;
    final clamped = index.clamp(0, moments.length - 1);
    activeStage.value = clamped;
    isCompleted.value = clamped == moments.length - 1;
    playbackController.seekTo(representativeSecondsForStage(clamped));
    if (isReducedMotion.value || _isAppPaused || isCompleted.value) {
      playbackController.setPaused(true);
    } else {
      playbackController.setPaused(false);
    }
  }

  void handleHeaderAction() {
    if (isAreaSelection) {
      backToWelcome();
    } else {
      replayPresentation();
    }
  }

  void replayPresentation() {
    if (isNavigating.value) return;
    currentStep.value = OnboardingScreenStep.welcome;
    activeStage.value = 0;
    isCompleted.value = false;

    if (isReducedMotion.value) {
      playbackController
        ..setPaused(true)
        ..seekTo(representativeSecondsForStage(0));
      return;
    }

    playbackController
      ..setPaused(_isAppPaused)
      ..restart();
  }

  Future<void> goToAreaSelection() async {
    if (isNavigating.value || isAreaSelection || _isShowingSubscriptionOffer) {
      return;
    }

    playbackController
      ..setPaused(true)
      ..seekTo(stableCarFrameSeconds);

    final userId = _currentUser?.id;
    if (userId != null && userId > 0) {
      final base =
          _progress ?? OnboardingProgressEntity.initialForNewUser(userId);
      unawaited(_persistProgress(base.markPresentationCompleted()));
    }

    if (_shouldPresentSubscriptionOffer()) {
      await _presentSubscriptionOffer();
      if (isClosed) return;
    }

    currentStep.value = OnboardingScreenStep.areaSelection;
  }

  bool _shouldPresentSubscriptionOffer() {
    if (_currentUser?.activeSubscription?.grantsAccess == true) {
      return false;
    }
    return showSubscriptionOffer != null ||
        Get.isRegistered<PremiumAccessPolicy>();
  }

  Future<void> _presentSubscriptionOffer() async {
    _isShowingSubscriptionOffer = true;
    try {
      final customPresenter = showSubscriptionOffer;
      if (customPresenter != null) {
        await customPresenter();
      } else {
        await PremiumAccessGuard().showBlockedBanner(
          showContinueButton: true,
          continueLabel: 'Agora não, continuar',
        );
      }
    } catch (error) {
      debugPrint(
        '[OnboardingController] Falha ao exibir oferta de assinatura: $error',
      );
    } finally {
      _isShowingSubscriptionOffer = false;
    }
  }

  void backToWelcome() {
    if (isNavigating.value || !isAreaSelection) return;
    replayPresentation();
  }

  Future<void> selectArea(OnboardingArea area) async {
    if (isNavigating.value) return;
    isNavigating.value = true;

    try {
      final userId = _currentUser?.id;
      if (userId != null && userId > 0) {
        final base =
            _progress ?? OnboardingProgressEntity.initialForNewUser(userId);
        final selected = base.selectPrimaryArea(area);
        if (area == OnboardingArea.work && !selected.isWorkCompleted) {
          final next = WorkStage.intro.apply(selected);
          final result = await onboardingRepository.saveProgress(next);
          if (result.isRight()) {
            _progress = next;
            _navigateOffAll(AppRoutes.workOnboarding);
            return;
          }
        }
        await _persistProgress(selected);
      }

      final initialTabIndex = area == OnboardingArea.work ? 2 : 0;
      _navigateOffAll(
        AppRoutes.initial,
        arguments: {'initialIndex': initialTabIndex},
      );
    } catch (error) {
      debugPrint(
        '[OnboardingController] Falha ao concluir escolha de area: $error',
      );
      isNavigating.value = false;
    }
  }

  Future<void> _persistProgress(OnboardingProgressEntity next) async {
    _progress = next;
    final result = await onboardingRepository.saveProgress(next);
    result.fold(
      (failure) => debugPrint(
        '[OnboardingController] Nao foi possivel salvar progresso: ${failure.message}',
      ),
      (saved) => _progress = saved,
    );
  }
}

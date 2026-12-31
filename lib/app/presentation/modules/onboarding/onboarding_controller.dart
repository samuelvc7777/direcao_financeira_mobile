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

import 'widgets/onboarding_rive_scene.dart';
import 'widgets/onboarding_welcome_content.dart';

typedef OnboardingNavigator = void Function(String route, {Object? arguments});

class OnboardingController extends GetxController {
  OnboardingController({
    required this.userCache,
    required this.onboardingRepository,
    OnboardingNavigator? navigateOffAll,
    OnboardingRivePlaybackController? playbackController,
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

    if (existing?.presentationStatus == OnboardingPresentationStatus.pending) {
      unawaited(_persistProgress(existing!.markPresentationInProgress()));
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
      final target = representativeSecondsForStage(activeStage.value);
      playbackController.seekTo(target);
    } else if (!isCompleted.value && !_isAppPaused) {
      playbackController.setPaused(false);
    }
  }

  void handleDurationResolved(double durationSeconds) {
    if (!durationSeconds.isFinite || durationSeconds <= 0) return;
    animationDurationSeconds.value = durationSeconds;
    if (isReducedMotion.value) {
      playbackController
        ..setPaused(true)
        ..seekTo(representativeSecondsForStage(activeStage.value));
    }
  }

  void handleElapsedChanged(double elapsedSeconds) {
    if (isReducedMotion.value) return;
    final nextStage = stageForElapsed(elapsedSeconds);
    if (activeStage.value != nextStage) {
      activeStage.value = nextStage;
    }
  }

  void handleAnimationCompleted() {
    isCompleted.value = true;
    if (activeStage.value != moments.length - 1) {
      activeStage.value = moments.length - 1;
    }
  }

  void setAppPaused(bool paused) {
    _isAppPaused = paused;
    if (paused) {
      playbackController.setPaused(true);
      return;
    }

    if (!isCompleted.value && !isReducedMotion.value) {
      playbackController.setPaused(false);
    }
  }

  void selectStage(int index) {
    if (isNavigating.value) return;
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

  Future<void> start() async {
    if (isNavigating.value) return;
    isNavigating.value = true;
    try {
      final id = _currentUser?.id;
      if (id != null && id > 0) {
        final base =
            _progress ?? OnboardingProgressEntity.initialForNewUser(id);
        await _persistProgress(base.markPresentationCompleted());
      }
      if (isClosed) return;
      final allowed = const PremiumAccessPolicy()
          .evaluate(userCache.getUser()?.activeSubscription)
          .isAllowed;
      _navigateOffAll(
        allowed ? AppRoutes.initial : AppRoutes.subscriptionRequired,
      );
    } catch (error) {
      debugPrint('[OnboardingController] Falha ao iniciar: $error');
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

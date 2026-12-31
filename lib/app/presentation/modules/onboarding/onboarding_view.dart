import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rive/rive.dart' as rive;

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import 'onboarding_controller.dart';
import '../journey/widgets/journey_tour_mascot.dart';
import 'widgets/onboarding_area_selection.dart';
import 'widgets/onboarding_header.dart';
import 'widgets/onboarding_rive_scene.dart';
import 'widgets/onboarding_welcome_content.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key, this.sceneBuilderOverride});

  /// Permite isolar o renderizador Rive nativo em testes de widget mantendo
  /// intacta a integração real com o arquivo `.riv`.
  final OnboardingSceneBuilder? sceneBuilderOverride;

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const double _panelOverlap = 26;
  static const double _panelCornerRadius = 28;

  late final OnboardingController _controller;
  final _guide = GlobalKey<JourneyTourMascotState>();
  late final AnimationController _entranceController;
  late final Animation<double> _headerOpacity;
  late final Animation<double> _panelOpacity;
  late final Animation<Offset> _panelSlide;

  bool _reduceMotion = false;
  bool _hasStartedEntrance = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<OnboardingController>();
    WidgetsBinding.instance.addObserver(this);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _headerOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.55, curve: AppMotion.standard),
    );
    _panelOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.18, 0.9, curve: AppMotion.standard),
    );
    _panelSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(_panelOpacity);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final shouldScheduleSync =
        !_hasStartedEntrance || _reduceMotion != disableAnimations;
    _reduceMotion = disableAnimations;

    if (!_hasStartedEntrance) {
      _hasStartedEntrance = true;
      if (disableAnimations) {
        _entranceController.value = 1;
      } else {
        _entranceController.forward();
      }
    } else if (disableAnimations && _entranceController.value < 1) {
      _entranceController.value = 1;
    }

    if (shouldScheduleSync) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.updateReduceMotion(disableAnimations);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isPaused = state != AppLifecycleState.resumed;
    _controller.setAppPaused(isPaused);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final topSafeInset = MediaQuery.paddingOf(context).top;
    final overlayStyle = colors.isDark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_controller.isAreaSelection) {
            _controller.backToWelcome();
          }
        },
        child: Scaffold(
          backgroundColor: colors.surface,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final totalHeight = constraints.maxHeight;
              final headerReserve = topSafeInset + 58;

              return Obx(() {
                final isAreaSelection = _controller.isAreaSelection;
                final activeStage = _controller.activeStage.value;
                final isNavigating = _controller.isNavigating.value;
                final reduceMotion =
                    _reduceMotion || _controller.isReducedMotion.value;
                final transitionDuration = reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 360);

                final welcomeMin = math.min(
                  headerReserve + 120.0,
                  totalHeight * 0.45,
                );
                final welcomeMax = math.max(welcomeMin, totalHeight - 310.0);
                final welcomeSceneHeight = (totalHeight * 0.545).clamp(
                  welcomeMin,
                  welcomeMax,
                );

                final choiceMin = math.min(
                  headerReserve + 92.0,
                  totalHeight * 0.36,
                );
                final choiceMax = math.max(choiceMin, totalHeight - 380.0);
                final choiceSceneHeight = (totalHeight * 0.425).clamp(
                  choiceMin,
                  choiceMax,
                );

                final targetSceneHeight = isAreaSelection
                    ? choiceSceneHeight
                    : welcomeSceneHeight;
                final panelTopMin = math.min(
                  headerReserve + 48.0,
                  totalHeight * 0.35,
                );
                final panelTopMax = math.max(panelTopMin, totalHeight - 240.0);
                final panelTop = (targetSceneHeight - _panelOverlap).clamp(
                  panelTopMin,
                  panelTopMax,
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedPositioned(
                      duration: transitionDuration,
                      curve: AppMotion.emphasized,
                      top: 0,
                      left: 0,
                      right: 0,
                      height: targetSceneHeight,
                      child: ColoredBox(
                        color: OnboardingScenePalette.skyTop,
                        child: Padding(
                          padding: EdgeInsets.only(top: topSafeInset + 40),
                          child: OnboardingRiveScene(
                            playbackController: _controller.playbackController,
                            onDurationResolved:
                                _controller.handleDurationResolved,
                            onElapsedChanged:
                                widget.sceneBuilderOverride == null
                                ? (_) {}
                                : _controller.handleElapsedChanged,
                            onCompleted: widget.sceneBuilderOverride == null
                                ? () {}
                                : _controller.handleAnimationCompleted,
                            reduceMotion: reduceMotion,
                            fit: rive.Fit.contain,
                            alignment: Alignment.bottomCenter,
                            sceneBuilderOverride: widget.sceneBuilderOverride,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: FadeTransition(
                        opacity: _headerOpacity,
                        child: OnboardingHeader(
                          actionLabel: isAreaSelection ? 'Voltar' : 'Rever',
                          actionSemanticLabel: isAreaSelection
                              ? 'Voltar para a apresentação'
                              : 'Rever apresentação',
                          onActionPressed: () {
                            if (!isAreaSelection && activeStage == 0) {
                              _guide.currentState?.replay();
                            }
                            _controller.handleHeaderAction();
                          },
                          reduceMotion: reduceMotion,
                          isActionEnabled: !isNavigating,
                        ),
                      ),
                    ),
                    if (widget.sceneBuilderOverride == null)
                      Positioned(
                        left: 10,
                        bottom: totalHeight - panelTop,
                        child: JourneyTourMascot(
                          key: _guide,
                          size: (panelTop - headerReserve - 50).clamp(
                            56.0,
                            168.0,
                          ),
                          mood: JourneyMascotMood.welcome,
                          clip: isNavigating
                              ? null
                              : isAreaSelection
                              ? 'areas'
                              : 'intro$activeStage',
                          onEnd: () {
                            if (!mounted ||
                                isAreaSelection ||
                                _controller.isAreaSelection ||
                                _controller.activeStage.value != activeStage)
                              return;
                            if (activeStage < _controller.moments.length - 1) {
                              _controller.selectStage(activeStage + 1);
                            } else {
                              _controller.handleAnimationCompleted();
                            }
                          },
                        ),
                      ),
                    AnimatedPositioned(
                      duration: transitionDuration,
                      curve: AppMotion.emphasized,
                      top: panelTop,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: FadeTransition(
                        opacity: _panelOpacity,
                        child: SlideTransition(
                          position: _panelSlide,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(_panelCornerRadius),
                              ),
                              border: colors.isDark
                                  ? Border(
                                      top: BorderSide(
                                        color: colors.borderSubtle,
                                      ),
                                    )
                                  : null,
                            ),
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(_panelCornerRadius),
                              ),
                              child: SafeArea(
                                top: false,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.xxl,
                                    AppSpacing.xxl + 2,
                                    AppSpacing.xxl,
                                    AppSpacing.xl,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : AppMotion.sheet,
                                    switchInCurve: AppMotion.standard,
                                    switchOutCurve: AppMotion.standard,
                                    transitionBuilder: (child, animation) {
                                      if (reduceMotion) return child;
                                      final slide = Tween<Offset>(
                                        begin: const Offset(0, 0.04),
                                        end: Offset.zero,
                                      ).animate(animation);
                                      return FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: slide,
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: isAreaSelection
                                        ? OnboardingAreaSelection(
                                            key: const ValueKey(
                                              OnboardingScreenStep
                                                  .areaSelection,
                                            ),
                                            reduceMotion: reduceMotion,
                                            isNavigating: isNavigating,
                                            onAreaSelected:
                                                _controller.selectArea,
                                          )
                                        : OnboardingWelcomeContent(
                                            key: const ValueKey(
                                              OnboardingScreenStep.welcome,
                                            ),
                                            moment: _controller.currentMoment,
                                            activeStage: activeStage,
                                            totalStages:
                                                _controller.moments.length,
                                            reduceMotion: reduceMotion,
                                            isNavigating: isNavigating,
                                            onStepSelected:
                                                _controller.selectStage,
                                            onStartPressed: () {
                                              _guide.currentState?.stop();
                                              _controller.goToAreaSelection();
                                            },
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              });
            },
          ),
        ),
      ),
    );
  }
}

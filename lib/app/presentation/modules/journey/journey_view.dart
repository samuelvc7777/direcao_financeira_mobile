import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_loading_indicator.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/premium_access_guard.dart';
import '../../../routes/app_pages.dart';
import 'journey_controller.dart';
import 'widgets/journey_status_banner.dart';
import 'widgets/journey_tour_overlay.dart';
import 'widgets/journey_tour_targets.dart';
import 'widgets/recordings_list_section.dart';
import 'widgets/rides_list_section.dart';
import 'widgets/shift_history_section.dart';

class JourneyView extends StatefulWidget {
  const JourneyView({super.key});

  @override
  State<JourneyView> createState() => _JourneyViewState();
}

class _JourneyViewState extends State<JourneyView>
    with SingleTickerProviderStateMixin {
  late final JourneyController controller;
  late final TabController _tabController;
  late int _selectedTabIndex;
  Worker? _tabIndexWorker;
  Worker? _loadingTourWorker;
  final JourneyTourTargets _tourTargets = JourneyTourTargets();
  OverlayEntry? _tourEntry;
  bool _pendingAutoTour = false;
  bool _autoTourStarted = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<JourneyController>();

    final args = Get.arguments;
    final initialTabIndex = args is Map
        ? (args['journeyInitialTabIndex'] as int? ?? 0).clamp(0, 2)
        : 0;
    controller.selectJourneyTab(initialTabIndex);
    _selectedTabIndex = controller.selectedJourneyTabIndex.value;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: _selectedTabIndex,
    );
    _tabController.addListener(_handleTabControllerChanged);
    _tabIndexWorker = ever<int>(
      controller.selectedJourneyTabIndex,
      _handleSelectedJourneyTabChanged,
    );

    _pendingAutoTour = _shouldStartOnboardingTour(args);
    if (_pendingAutoTour) {
      _loadingTourWorker = ever<bool>(controller.isLoading, (loading) {
        if (!loading) _maybeStartAutoTour();
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      unawaited(controller.refreshRuntimeStateAfterForegroundOpen());
      if (_pendingAutoTour && !controller.isLoading.value) {
        _maybeStartAutoTour();
      }
    });
  }

  bool _shouldStartOnboardingTour(Object? args) {
    if (args is Map && args['startJourneyTour'] == true) {
      return true;
    }
    if (!Get.isRegistered<UserCache>() ||
        !Get.isRegistered<IOnboardingRepository>()) {
      return false;
    }
    final userId = Get.find<UserCache>().getUser()?.id;
    if (userId == null || userId <= 0) return false;
    final progress = Get.find<IOnboardingRepository>().getProgressSync(userId);
    return progress?.pendingWorkStage == WorkStage.tour;
  }

  void _maybeStartAutoTour() {
    if (!_pendingAutoTour || _autoTourStarted || !mounted) return;
    _autoTourStarted = true;
    _loadingTourWorker?.dispose();
    _loadingTourWorker = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTour(isReplay: false);
    });
  }

  void _startTour({required bool isReplay}) {
    if (!mounted || _tourEntry != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final steps = buildJourneyTourSteps(_tourTargets);
    _tourEntry = OverlayEntry(
      builder: (_) => JourneyTourOverlay(
        steps: steps,
        isReplay: isReplay,
        onSelectTab: controller.selectJourneyTab,
        onComplete: () => _finishTour(isReplay: isReplay, openFinance: false),
        onConfigureFinance: () =>
            _finishTour(isReplay: isReplay, openFinance: true),
        onSkip: () => _finishTour(isReplay: isReplay, openFinance: false),
      ),
    );
    overlay.insert(_tourEntry!);
  }

  void _removeTourOverlay() {
    _tourEntry?.remove();
    _tourEntry = null;
  }

  Future<void> _finishTour({
    required bool isReplay,
    required bool openFinance,
  }) async {
    _removeTourOverlay();
    if (controller.selectedJourneyTabIndex.value != 0) {
      controller.selectJourneyTab(0);
    }

    if (isReplay) return;

    await _markWorkTourCompleted(openFinance: openFinance);
    if (!mounted || !openFinance) return;

    Get.offAllNamed(
      AppRoutes.initial,
      arguments: const {'initialIndex': 0, 'startFinanceTour': true},
    );
  }

  Future<void> _markWorkTourCompleted({required bool openFinance}) async {
    if (!Get.isRegistered<UserCache>() ||
        !Get.isRegistered<IOnboardingRepository>()) {
      return;
    }
    final userId = Get.find<UserCache>().getUser()?.id;
    if (userId == null || userId <= 0) return;

    final repository = Get.find<IOnboardingRepository>();
    final current =
        repository.getProgressSync(userId) ??
        OnboardingProgressEntity.initialForNewUser(
          userId,
        ).selectPrimaryArea(OnboardingArea.work);
    final completed = WorkStage.completeWork(current);
    final next = openFinance
        ? completed
              .selectPrimaryArea(OnboardingArea.finance)
              .copyWith(primaryArea: OnboardingArea.work)
        : completed;

    await repository.saveProgress(next);
  }

  @override
  void dispose() {
    _removeTourOverlay();
    _loadingTourWorker?.dispose();
    _tabIndexWorker?.dispose();
    _tabController.removeListener(_handleTabControllerChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabControllerChanged() {
    final index = _tabController.index;
    if (_selectedTabIndex == index) {
      return;
    }

    setState(() {
      _selectedTabIndex = index;
    });

    if (controller.selectedJourneyTabIndex.value != index) {
      controller.selectJourneyTab(index);
    }
  }

  void _handleSelectedJourneyTabChanged(int index) {
    if (!mounted) {
      return;
    }

    if (_tabController.index != index) {
      _tabController.animateTo(index);
    }

    if (_selectedTabIndex != index) {
      setState(() {
        _selectedTabIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return JourneyTourScope(
      targets: _tourTargets,
      child: Scaffold(
        backgroundColor: colors.background,
        body: PageContent(
          child: SafeArea(
            child: Obx(() {
              if (controller.isLoading.value) {
                return AppLoadingScreen(
                  label: 'Carregando jornada...',
                  accentColor: colors.primary,
                );
              }

              return NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverToBoxAdapter(
                    child: CustomAppBar(
                      title: 'Jornada',
                      subtitle: 'Controle de turnos e corridas',
                      leadingIcon: AppIcons.workHistory,
                      showBackButton: false,
                      primary: false,
                      actions: [
                        IconButton(
                          key: _tourTargets.helpButton,
                          tooltip: 'Como funciona a Jornada',
                          icon: AppIcon(
                            AppIcons.help,
                            color: colors.textSecondary,
                            size: AppIconSize.lg,
                          ),
                          onPressed: () => _startTour(isReplay: true),
                        ),
                      ],
                    ),
                  ),
                  const SliverToBoxAdapter(child: JourneyStatusBanner()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: Responsive.hp(
                          context,
                          4.0,
                        ).clamp(16.0, 24.0),
                        vertical: Responsive.vp(context, 1.5).clamp(12.0, 20.0),
                      ),
                      child: Container(
                        key: _tourTargets.tabsBar,
                        height: Responsive.vp(context, 6.0).clamp(48.0, 56.0),
                        decoration: BoxDecoration(
                          color: colors.surfaceSubtle,
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(
                            color: colors.borderSubtle,
                            width: 1.5,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: TabBar(
                            controller: _tabController,
                            onTap: controller.selectJourneyTab,
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: colors.transparent,
                            indicator: BoxDecoration(
                              color: colors.primary,
                              borderRadius: AppRadius.smAll,
                            ),
                            labelColor: colors.onPrimary,
                            labelStyle: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: Responsive.sp(
                                context,
                                14,
                              ).clamp(12.0, 15.0),
                            ),
                            unselectedLabelColor: colors.textSecondary,
                            unselectedLabelStyle: textTheme.labelLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: Responsive.sp(
                                    context,
                                    14,
                                  ).clamp(12.0, 15.0),
                                ),
                            splashBorderRadius: AppRadius.smAll,
                            tabs: [
                              Tab(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppIcon(
                                      AppIcons.work,
                                      size: Responsive.sp(
                                        context,
                                        18,
                                      ).clamp(16.0, 20.0),
                                    ),
                                    SizedBox(
                                      width: Responsive.hp(
                                        context,
                                        1.5,
                                      ).clamp(6.0, 10.0),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: const Text('Turnos'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Tab(
                                key: _tourTargets.ridesTabButton,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppIcon(
                                      AppIcons.car,
                                      size: Responsive.sp(
                                        context,
                                        18,
                                      ).clamp(16.0, 20.0),
                                    ),
                                    SizedBox(
                                      width: Responsive.hp(
                                        context,
                                        1.5,
                                      ).clamp(6.0, 10.0),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: const Text('Corridas'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Tab(
                                key: _tourTargets.recordingsTabButton,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppIcon(
                                      AppIcons.videocam,
                                      size: Responsive.sp(
                                        context,
                                        18,
                                      ).clamp(16.0, 20.0),
                                    ),
                                    SizedBox(
                                      width: Responsive.hp(
                                        context,
                                        1.5,
                                      ).clamp(6.0, 10.0),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: const Text('Gravacoes'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                body: _JourneyTabsBody(tabController: _tabController),
              );
            }),
          ),
        ),
        floatingActionButton: _selectedTabIndex == 1
            ? FloatingActionButton.extended(
                key: _tourTargets.importRideFab,
                heroTag: 'import-ride-photo',
                onPressed: () => PremiumAccessGuard().run(() async {
                  final result = await Get.toNamed(
                    AppRoutes.journeyImportRidePhoto,
                  );
                  if (result == true) {
                    await controller.refreshJourneyData(silent: true);
                  }
                }),
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                icon: const AppIcon(AppIcons.photoCameraBack),
                label: const Text('Importar print'),
              )
            : null,
      ),
    );
  }
}

class _JourneyTabsBody extends StatelessWidget {
  const _JourneyTabsBody({required this.tabController});

  final TabController tabController;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontalPadding = width < 360
            ? 8.0
            : width < 430
            ? 12.0
            : 16.0;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(overscroll: false),
            child: TabBarView(
              controller: tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                ShiftHistorySection(),
                RidesListSection(),
                RecordingsListSection(),
              ],
            ),
          ),
        );
      },
    );
  }
}

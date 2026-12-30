import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/utils/responsive.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_loading_indicator.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/premium_access_guard.dart';
import '../../../routes/app_pages.dart';
import 'journey_controller.dart';
import 'widgets/journey_status_banner.dart';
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      unawaited(controller.refreshRuntimeStateAfterForegroundOpen());
    });
  }

  @override
  void dispose() {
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

    return Scaffold(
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
                  child: const CustomAppBar(
                    title: 'Jornada',
                    subtitle: 'Controle de turnos e corridas',
                    leadingIcon: AppIcons.workHistory,
                    showBackButton: false,
                    primary: false,
                  ),
                ),
                const SliverToBoxAdapter(child: JourneyStatusBanner()),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.hp(context, 4.0).clamp(16.0, 24.0),
                      vertical: Responsive.vp(context, 1.5).clamp(12.0, 20.0),
                    ),
                    child: Container(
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
                          unselectedLabelStyle: textTheme.labelLarge?.copyWith(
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

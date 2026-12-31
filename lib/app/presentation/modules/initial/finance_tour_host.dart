import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../../routes/app_pages.dart';
import '../../widgets/premium_access_guard.dart';
import '../home/home_controller.dart';
import '../home/widgets/finance_tour.dart';
import '../journey/widgets/journey_tour_overlay.dart';
import 'initial_controller.dart';

/// Fica acima das duas abas, mas dentro da rota para não cobrir outras telas.
class FinanceTourHost extends StatefulWidget {
  const FinanceTourHost({super.key, required this.child});
  final Widget child;

  @override
  State<FinanceTourHost> createState() => _FinanceTourHostState();
}

class _FinanceTourHostState extends State<FinanceTourHost> {
  final _tabs = Get.find<InitialController>();
  final _targets = FinanceTourTargets();
  late final _steps = _targets.steps();
  bool _active = false;
  bool _replay = false;
  Worker? _ready;

  OnboardingProgressEntity? _progress() {
    if (!Get.isRegistered<UserCache>() ||
        !Get.isRegistered<IOnboardingRepository>())
      return null;
    final id = Get.find<UserCache>().getUser()?.id;
    if (id == null || id <= 0) return null;
    return Get.find<IOnboardingRepository>().getProgressSync(id);
  }

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (_tabs.currentIndex.value != 0 ||
        (args is Map && args['openBankAccounts'] == true))
      return;
    final requested = args is Map && args['startFinanceTour'] == true;
    if (!requested && _progress()?.pendingFinanceTour != true) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _active) return;
      final loading = Get.find<HomeController>().isLoading;
      if (!loading.value && _tabs.currentIndex.value == 0) {
        _start();
        return;
      }
      _ready = everAll([loading, _tabs.currentIndex], (_) {
        if (!loading.value && _tabs.currentIndex.value == 0) _start();
      });
    });
  }

  void _start({bool replay = false}) {
    if (!mounted || _active) return;
    _ready?.dispose();
    _ready = null;
    setState(() {
      _active = true;
      _replay = replay;
    });
  }

  void _finish() {
    if (!_active) return;
    setState(() => _active = false);
    if (_tabs.currentIndex.value != 0) _tabs.changeTab(0);
    if (_replay) return;
    final progress = _progress();
    if (progress == null || !progress.pendingFinanceTour) return;
    unawaited(_saveSeen(progress));
  }

  Future<void> _saveSeen(OnboardingProgressEntity progress) async {
    final result = await Get.find<IOnboardingRepository>().saveProgress(
      progress.completeStep(OnboardingSteps.financeTourSeen),
    );
    result.fold(
      (failure) => debugPrint('Tour de Finanças: ${failure.message}'),
      (_) {},
    );
  }

  @override
  void dispose() {
    _ready?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _active) _finish();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          FinanceTourScope(
            targets: _targets,
            onReplay: () => _start(replay: true),
            child: widget.child,
          ),
          if (_active)
            JourneyTourOverlay(
              steps: _steps,
              isReplay: _replay,
              onSelectTab: (index) {
                if (_tabs.currentIndex.value != index) _tabs.changeTab(index);
              },
              onComplete: _finish,
              onSkip: _finish,
              finishLabel: 'Ir para o Início',
              configureLabel: 'Gerenciar minhas contas',
              onConfigureFinance: () {
                _finish();
                PremiumAccessGuard().run(
                  () => Get.toNamed(AppRoutes.bankAccounts),
                );
              },
            ),
        ],
      ),
    );
  }
}

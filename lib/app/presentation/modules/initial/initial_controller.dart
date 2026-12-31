import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../domain/entities/onboarding_progress_entity.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import '../../../routes/app_pages.dart';
import '../home/home_binding.dart';
import '../journey/journey_binding.dart';
import '../settings/settings_binding.dart';
import '../transactions/transactions_binding.dart';

class InitialController extends GetxController {
  // Controle da aba atual selecionada na Bottom Navigation
  var currentIndex = 0.obs;
  final visitedIndexes = <int>{0}.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    final hasPendingJourneyTour = _hasPendingJourneyTour();
    final initialIndex = args is Map && args['initialIndex'] is int
        ? (args['initialIndex'] as int).clamp(0, 3)
        : (hasPendingJourneyTour ? 2 : 0);

    _ensureTabDependencies(0);
    if (initialIndex != 0) {
      changeTab(initialIndex);
    }
  }

  bool _hasPendingJourneyTour() {
    if (!Get.isRegistered<UserCache>() ||
        !Get.isRegistered<IOnboardingRepository>()) {
      return false;
    }
    final userId = Get.find<UserCache>().getUser()?.id;
    if (userId == null || userId <= 0) return false;
    return Get.find<IOnboardingRepository>()
            .getProgressSync(userId)
            ?.pendingWorkStage ==
        WorkStage.tour;
  }

  @override
  void onReady() {
    super.onReady();
    final args = Get.arguments;
    if (args is Map && args['openBankAccounts'] == true) {
      Get.toNamed(AppRoutes.bankAccounts);
    }
  }

  void changeTab(int index) {
    if (!visitedIndexes.contains(index)) {
      visitedIndexes.add(index);
    }
    _ensureTabDependencies(index);
    currentIndex.value = index;
  }

  bool isTabLoaded(int index) => visitedIndexes.contains(index);

  void _ensureTabDependencies(int index) {
    switch (index) {
      case 0:
        HomeBinding().dependencies();
        break;
      case 1:
        TransactionsBinding().dependencies();
        break;
      case 2:
        JourneyBinding().dependencies();
        break;
      case 3:
        SettingsBinding().dependencies();
        break;
    }
  }
}

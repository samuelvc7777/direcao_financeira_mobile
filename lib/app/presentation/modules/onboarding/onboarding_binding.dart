import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../domain/repositories/i_onboarding_repository.dart';
import 'onboarding_controller.dart';

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<OnboardingController>()) {
      Get.lazyPut<OnboardingController>(
        () => OnboardingController(
          userCache: Get.find<UserCache>(),
          onboardingRepository: Get.find<IOnboardingRepository>(),
        ),
      );
    }
  }
}

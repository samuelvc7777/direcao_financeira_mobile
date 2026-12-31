import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/session/user_cache.dart';
import '../../../domain/entities/help_video_entity.dart';
import '../../../domain/repositories/i_auth_repository.dart';
import '../../../domain/services/premium_access_policy.dart';
import '../../../routes/app_pages.dart';
import '../../widgets/premium_access_banner.dart';
import '../../widgets/premium_access_guard.dart';
import '../help/widgets/help_video_fullscreen_view.dart';
import 'subscription_controller.dart';

class RequiredSubscriptionView extends StatefulWidget {
  const RequiredSubscriptionView({super.key});

  @override
  State<RequiredSubscriptionView> createState() =>
      _RequiredSubscriptionViewState();
}

class _RequiredSubscriptionViewState extends State<RequiredSubscriptionView> {
  final controller = Get.find<SubscriptionController>();
  final guard = PremiumAccessGuard();
  late final Future<HelpVideoEntity?> video = guard.loadDemoVideo();
  late final Worker subscriptionWatcher;
  bool leaving = false;

  @override
  void initState() {
    super.initState();
    // O controller termina de sincronizar o cache antes de encerrar a carga.
    subscriptionWatcher = ever(controller.isLoading, (_) => checkAccess());
    WidgetsBinding.instance.addPostFrameCallback((_) => checkAccess());
  }

  void checkAccess() {
    if (!mounted || leaving || controller.isLoading.value) return;
    const policy = PremiumAccessPolicy();
    if (!policy.evaluate(controller.activeSubscription.value).isAllowed ||
        !policy
            .evaluate(Get.find<UserCache>().getUser()?.activeSubscription)
            .isAllowed) {
      return;
    }
    leaving = true;
    Get.offAllNamed(AppRoutes.initial);
  }

  Future<void> logout() async {
    if (leaving) return;
    leaving = true;
    await Get.find<IAuthRepository>().logout();
    if (mounted) Get.offAllNamed(AppRoutes.login);
  }

  @override
  void dispose() {
    subscriptionWatcher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Assinatura'),
          actions: [
            IconButton(
              tooltip: 'Verificar assinatura',
              icon: const Icon(Icons.refresh),
              onPressed: controller.reloadData,
            ),
            TextButton(onPressed: logout, child: const Text('Sair')),
          ],
        ),
        body: FutureBuilder<HelpVideoEntity?>(
          future: video,
          builder: (context, snapshot) {
            final demo = snapshot.data;
            return Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              final busy =
                  controller.isPurchaseLoading.value ||
                  controller.isRestoringPurchases.value ||
                  controller.isStoreSyncingPurchase.value;
              return PremiumAccessBanner(
                demoVideo: demo,
                onWatchDemoVideo: demo == null
                    ? null
                    : () => Get.to<void>(
                        () => HelpVideoFullscreenView(video: demo),
                        fullscreenDialog: true,
                      ),
                onViewSubscription: () => Get.toNamed(AppRoutes.subscription),
                onRestoreSubscription: busy
                    ? null
                    : controller.restorePurchases,
                onStartTrial: busy
                    ? null
                    : (plan) {
                        guard.selectPlan(controller, plan);
                        controller.purchaseSelectedPlan();
                      },
              );
            });
          },
        ),
      ),
    );
  }
}

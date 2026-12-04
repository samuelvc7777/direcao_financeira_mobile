import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/plan_entity.dart';
import '../../../domain/entities/subscription_entity.dart';
import '../../widgets/custom_app_bar.dart';
import 'subscription_controller.dart';

class SubscriptionView extends GetView<SubscriptionController> {
  const SubscriptionView({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = context.theme.colorScheme;

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: const CustomAppBar(title: 'Minha Assinatura'),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator(color: cs.primary));
        }

        final error = controller.errorMessage.value;
        if (error != null) {
          return _SubscriptionErrorState(
            message: error,
            onRetry: controller.reloadData,
          );
        }

        final activeSubscription = controller.activeSubscription.value;
        return RefreshIndicator(
          color: cs.primary,
          onRefresh: controller.reloadData,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              final horizontalPadding = isWide ? 28.0 : 16.0;
              const contentWidth = 560.0;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  18,
                  horizontalPadding,
                  28,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentWidth),
                      child: activeSubscription == null
                          ? _SubscribeExperience(controller: controller)
                          : _ActivePlanExperience(
                              controller: controller,
                              subscription: activeSubscription,
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
}

class _SubscribeExperience extends StatelessWidget {
  const _SubscribeExperience({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SubscriptionHeader(
          icon: Icons.route_rounded,
          title: 'Direção Financeira Premium',
          description:
              'Acompanhe seus ganhos, registre turnos e avalie corridas com o Semáforo.',
        ),
        const SizedBox(height: 28),
        Text('Escolha seu plano', style: _heading(context)),
        const SizedBox(height: 12),
        _PlanPicker(controller: controller),
        const SizedBox(height: 24),
        _Checkout(controller: controller),
        _RestorePurchases(controller: controller),
      ],
    );
  }
}

class _ActivePlanExperience extends StatelessWidget {
  const _ActivePlanExperience({
    required this.controller,
    required this.subscription,
  });

  final SubscriptionController controller;
  final SubscriptionEntity subscription;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final plan = subscription.plan ?? controller.selectedPlan;
      final isManagedByPlay = subscription.isGooglePlayManaged;
      final endDate = controller.formatDate(subscription.endDate);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SubscriptionHeader(
            icon: Icons.event_available_outlined,
            title: _planName(plan),
            description: subscription.autoRenew
                ? controller.formatStatus(subscription.status)
                : 'Renovação cancelada. Acesso até $endDate.',
          ),
          const SizedBox(height: 24),
          Text('Detalhes do plano', style: _heading(context)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                if (plan != null) ...[
                  _DetailRow(
                    label: 'Valor',
                    value: controller.planPriceLabel(plan),
                  ),
                  const Divider(height: 1),
                  _DetailRow(
                    label: 'Ciclo',
                    value: '${plan.durationDays} dias',
                  ),
                  const Divider(height: 1),
                ],
                _DetailRow(label: 'Validade', value: endDate),
                const Divider(height: 1),
                _DetailRow(
                  label: 'Gerenciada por',
                  value: isManagedByPlay
                      ? 'Google Play'
                      : 'Painel administrativo',
                ),
              ],
            ),
          ),
          if (!subscription.autoRenew) ...[
            const SizedBox(height: 28),
            Text('Reativar assinatura', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            _PlanPicker(controller: controller),
            const SizedBox(height: 20),
            _Checkout(controller: controller, isReactivation: true),
          ],
          if (isManagedByPlay) _RestorePurchases(controller: controller),
        ],
      );
    });
  }
}

class _SubscriptionHeader extends StatelessWidget {
  const _SubscriptionHeader({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 26, color: AppColors.sky),
          const SizedBox(height: 14),
          Text(
            title,
            style: text.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: text.bodyMedium?.copyWith(
              color: AppColors.textPrimaryDark.withValues(alpha: 0.84),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanPicker extends StatelessWidget {
  const _PlanPicker({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.hasPlanCatalog.value || controller.plans.isEmpty) {
        return const Text('Nenhum plano disponível no momento.');
      }

      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final selectedId = controller.selectedPlanId.value;
      final borderRadius = BorderRadius.circular(14);
      final accent = theme.brightness == Brightness.dark
          ? AppColors.sky
          : colors.primary;

      return Column(
        spacing: 10,
        children: [
          for (final plan in controller.plans)
            Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: borderRadius,
                side: BorderSide(
                  color: selectedId == plan.id ? accent : colors.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Semantics(
                checked: selectedId == plan.id,
                inMutuallyExclusiveGroup: true,
                child: Ink(
                  color: selectedId == plan.id
                      ? accent.withValues(alpha: 0.07)
                      : Colors.transparent,
                  child: InkWell(
                    onTap: () => controller.selectedPlanId.value = plan.id,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _PlanSummary(
                              controller: controller,
                              plan: plan,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            selectedId == plan.id
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 22,
                            color: selectedId == plan.id
                                ? accent
                                : colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.controller, required this.plan});

  final SubscriptionController controller;
  final PlanEntity plan;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final trial = controller.planTrialLabel(plan);
      final unavailable =
          controller.usesPlayStoreBilling &&
          !controller.isStoreCatalogLoading.value &&
          !controller.hasStoreProductForPlan(plan);
      final caption = theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _planName(plan),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: controller.planPriceLabel(plan),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: ' / ${_billingCycleLabel(plan)}',
                  style: caption,
                ),
              ],
            ),
          ),
          if (trial != null) ...[
            const SizedBox(height: 6),
            Text('$trial · cobrança após o teste', style: caption),
          ],
          if (unavailable) ...[
            const SizedBox(height: 4),
            Text('Indisponível na Google Play', style: caption),
          ],
        ],
      );
    });
  }
}

class _Checkout extends StatelessWidget {
  const _Checkout({required this.controller, this.isReactivation = false});

  final SubscriptionController controller;
  final bool isReactivation;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final theme = Theme.of(context);
      final plan = controller.selectedPlan;
      final storeError = controller.storeErrorMessage.value;
      final storeAvailable = controller.usesPlayStoreBilling;
      final storeLoading = controller.isStoreCatalogLoading.value;
      final isPurchasing =
          controller.isActionLoading.value ||
          controller.isPurchaseLoading.value ||
          controller.isStoreSyncingPurchase.value;
      final label = switch (controller.ctaLabelForSelectedPlan()) {
        'SELECIONE UM PLANO' => 'Selecione um plano',
        'RENOVAR NA PLAY STORE' => 'Renovar na Google Play',
        'COMECAR TESTE GRATIS' => 'Começar teste grátis',
        _ => 'Assinar na Google Play',
      };

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (storeLoading) ...[
            const LinearProgressIndicator(
              semanticsLabel: 'Carregando preços da Google Play',
            ),
            const SizedBox(height: 12),
          ] else if (storeError != null || !storeAvailable) ...[
            Text(
              storeError ?? 'A Google Play está indisponível neste aparelho.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (plan != null &&
              storeAvailable &&
              controller.hasStoreProductForPlan(plan)) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _subscriptionTermsFull(controller, plan),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
          _PurchaseButton(
            label: isReactivation && plan != null
                ? 'Reativar assinatura'
                : label,
            busy: isPurchasing,
            onPressed: controller.canPurchaseSelectedPlan
                ? controller.purchaseSelectedPlan
                : null,
          ),
        ],
      );
    });
  }
}

class _PurchaseButton extends StatelessWidget {
  const _PurchaseButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Processando assinatura',
              ),
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}

class _RestorePurchases extends StatelessWidget {
  const _RestorePurchases({required this.controller});

  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.usesPlayStoreBilling) return const SizedBox.shrink();
      final restoring = controller.isRestoringPurchases.value;
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextButton(
          onPressed: restoring ? null : controller.restorePurchases,
          child: Text(restoring ? 'Restaurando compras…' : 'Restaurar compras'),
        ),
      );
    });
  }
}

class _SubscriptionErrorState extends StatelessWidget {
  const _SubscriptionErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Não foi possível carregar sua assinatura.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle? _heading(BuildContext context) => Theme.of(
  context,
).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600);

String _planName(PlanEntity? plan) {
  final name = plan?.name.trim() ?? '';
  return name.isEmpty ? 'Plano Premium' : name;
}

String _subscriptionTermsFull(
  SubscriptionController controller,
  PlanEntity plan,
) {
  final product = controller.storeProductForPlan(plan);
  final price = controller.planPriceLabel(plan);
  final cycle = _billingCycleLabel(plan);
  final trialDays = product?.trialDays;

  if (trialDays != null && trialDays > 0) {
    return 'Teste grátis por $trialDays dias, encerrando $trialDays dias após a ativação. '
        'Ao final do teste, a assinatura será cobrada automaticamente: $price a cada $cycle. '
        'Para não ser cobrado, cancele antes do fim do teste na Google Play, em Pagamentos e assinaturas > Assinaturas.';
  }

  return 'Ao confirmar, a assinatura será cobrada pela Google Play: $price a cada $cycle, com renovação automática. '
      'Você pode cancelar quando quiser na Google Play, em Pagamentos e assinaturas > Assinaturas.';
}

String _billingCycleLabel(PlanEntity plan) {
  if (plan.durationDays >= 360) {
    return 'ano';
  }
  if (plan.durationDays >= 28 && plan.durationDays <= 31) {
    return 'mês';
  }
  return '${plan.durationDays} dias';
}

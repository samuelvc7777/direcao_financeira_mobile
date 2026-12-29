import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../widgets/adaptive_layout.dart';
import 'home_controller.dart';
import 'widgets/accounts_section.dart';
import 'widgets/balance_card.dart';
import 'widgets/credit_cards_section.dart';
import 'widgets/expenses_chart_section.dart';
import 'widgets/goals_section.dart';
import 'widgets/home_design.dart';
import 'widgets/month_selector.dart';
import 'widgets/recent_transactions_section.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final loading = controller.isLoading.value;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: AppSpacing.md,
                      children: [
                        homeIcon(
                          AppIcons.dashboard,
                          colors.accentInfoSoft,
                          colors.accentInfo,
                          radius: AppRadius.sm,
                          iconSize: AppIconSize.lg,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Início', style: design.headline),
                              Text(
                                'Resumo financeiro do mês',
                                style: design.body,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const MonthSelector(),
                    const SizedBox(height: AppSpacing.md),
                    if (loading)
                      const HomeBalanceSkeleton()
                    else
                      AdaptiveColumns(
                        spacing: AppSpacing.xl,
                        first: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.xl,
                          children: [
                            const BalanceCard(),
                            const AccountsSection(),
                            CreditCardsSection(controller: controller),
                          ],
                        ),
                        second: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.xl,
                          children: [
                            const ExpensesChartSection(),
                            RecentTransactionsSection(
                              onViewAllTransactions:
                                  controller.openTransactionsTab,
                            ),
                            const GoalsSection(),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

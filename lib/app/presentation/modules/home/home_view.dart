import 'package:flutter/material.dart';
import 'package:get/get.dart';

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
    return Scaffold(
      backgroundColor: design.background,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final loading = controller.isLoading.value;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        homeIcon(
                          Icons.dashboard,
                          design.tone(0xffdde1ff, 0xff1e40af),
                          design.tone(0xff001453, 0xffffffff),
                          radius: 12,
                          iconSize: 24,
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
                    const SizedBox(height: 12),
                    const MonthSelector(),
                    const SizedBox(height: 12),
                    if (loading)
                      const HomeBalanceSkeleton()
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 20,
                        children: [
                          const BalanceCard(),
                          const AccountsSection(),
                          CreditCardsSection(controller: controller),
                          const ExpensesChartSection(),
                          RecentTransactionsSection(
                            onViewAllTransactions:
                                controller.openTransactionsTab,
                          ),
                          const GoalsSection(),
                        ],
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

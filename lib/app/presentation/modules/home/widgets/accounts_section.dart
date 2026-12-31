import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/bank_account_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';
import 'finance_tour.dart';

class AccountsSection extends GetView<HomeController> {
  const AccountsSection({super.key});

  void _manage() =>
      PremiumAccessGuard().run(() => Get.toNamed('/bank-accounts'));

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    final colors = context.colors;
    return Obx(() {
      final accounts = controller.contas;
      final visible = controller.isBalanceVisible.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          HomeSectionHeading(
            'Minhas contas',
            key: FinanceTourScope.maybeOf(context)?.targets.accounts,
            dot: colors.teal,
            onPressed: _manage,
          ),
          if (accounts.isEmpty)
            homeEmpty(
              design,
              'Nenhuma conta ativa',
              AppIcons.wallet,
              colors.tealSoft,
              colors.onTealSoft,
              title: 'Minhas contas',
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  for (final account in accounts)
                    SizedBox(
                      width: 176,
                      child: Material(
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: colors.borderSubtle),
                          borderRadius: AppRadius.mdAll,
                        ),
                        color: colors.surfaceSubtle,
                        child: InkWell(
                          borderRadius: AppRadius.mdAll,
                          onTap: _manage,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md + 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: AppSpacing.sm,
                              children: [
                                Row(
                                  spacing: AppSpacing.sm,
                                  children: [
                                    homeIcon(
                                      account.accountType == AccountType.wallet
                                          ? AppIcons.wallet
                                          : AppIcons.bank,
                                      colors.tealSoft,
                                      colors.onTealSoft,
                                      size: 32,
                                      iconSize: AppIconSize.md - 2,
                                      radius: AppRadius.sm,
                                    ),
                                    Expanded(
                                      child: Text(
                                        account.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: design.label,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  design.money(account.currentBalance, visible),
                                  style: design.title,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          homeTotal(
            design,
            'Saldo total',
            design.money(controller.saldoTotal, visible),
          ),
        ],
      );
    });
  }
}

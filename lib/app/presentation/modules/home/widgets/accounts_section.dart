import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/bank_account_entity.dart';
import '../../../widgets/premium_access_guard.dart';
import '../home_controller.dart';
import 'home_design.dart';

class AccountsSection extends GetView<HomeController> {
  const AccountsSection({super.key});

  void _manage() =>
      PremiumAccessGuard().run(() => Get.toNamed('/bank-accounts'));

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return Obx(() {
      final accounts = controller.contas;
      final visible = controller.isBalanceVisible.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HomeSectionHeading(
            'Minhas contas',
            dot: HomeDesign.cyan,
            onPressed: _manage,
          ),
          if (accounts.isEmpty)
            homeEmpty(
              design,
              'Nenhuma conta ativa',
              Icons.account_balance_wallet_outlined,
              design.tone(0xffd8f6ff, 0xff004e5c),
              design.tone(0xff001f26, 0xffd8f6ff),
              title: 'Minhas contas',
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                spacing: 12,
                children: [
                  for (final account in accounts)
                    SizedBox(
                      width: 176,
                      child: Material(
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: design.outline),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        color: design.surface,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _manage,
                          child: Padding(
                            padding: const EdgeInsets.all(13),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Row(
                                  spacing: 8,
                                  children: [
                                    homeIcon(
                                      account.accountType == AccountType.wallet
                                          ? Icons
                                                .account_balance_wallet_outlined
                                          : Icons.account_balance_outlined,
                                      design.tone(0xffd8f6ff, 0xff004e5c),
                                      design.tone(0xff001f26, 0xffd8f6ff),
                                      size: 32,
                                      iconSize: 18,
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

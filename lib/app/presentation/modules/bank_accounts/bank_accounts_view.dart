import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/entities/bank_account_entity.dart';
import '../../widgets/finance_management_design.dart';
import '../home/home_controller.dart';
import '../home/widgets/home_design.dart';
import 'bank_accounts_controller.dart';
import 'widgets/bank_account_form_sheet.dart';

class BankAccountsView extends StatefulWidget {
  const BankAccountsView({super.key});

  @override
  State<BankAccountsView> createState() => _BankAccountsViewState();
}

class _BankAccountsViewState extends State<BankAccountsView> {
  static const _section = FinanceSection.accounts;
  late final _controller = Get.find<BankAccountsController>();
  late final _visible = Get.isRegistered<HomeController>()
      ? Get.find<HomeController>().isBalanceVisible
      : true.obs;

  void _openForm([BankAccountEntity? account]) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            BankAccountFormSheet(account: account, controller: _controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    return FinancePage(
      section: _section,
      child: Obx(() {
        if (_controller.isLoading.value) {
          return const FinanceLoading(section: _section);
        }
        if (_controller.errorMessage.value case final message?) {
          return FinanceLoadError(message, _controller.loadBankAccounts);
        }
        final active = _controller.activeAccounts;
        final inactive = _controller.inactiveAccounts;
        if (active.isEmpty && inactive.isEmpty) {
          return FinanceEmpty(
            section: _section,
            title: 'Nenhuma conta cadastrada',
            message:
                'Cadastre sua primeira conta corrente, poupança, carteira ou investimento para acompanhar seu saldo total.',
            onAdd: _openForm,
          );
        }

        final visible = _visible.value;
        final totalCents = active.fold(
          0,
          (sum, account) => sum + account.currentBalanceCents,
        );
        final accounts = [...active, ...inactive];
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          itemCount: accounts.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _AccountSummary(
                  balance: design.money(totalCents / 100, visible),
                  visible: visible,
                  active: active.length,
                  inactive: inactive.length,
                  refreshedAt: _controller.lastLoadedAt,
                  onVisibilityChanged: _visible.toggle,
                ),
              );
            }
            if (index == 1) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FinanceSectionTitle(section: _section, onAdd: _openForm),
              );
            }
            final account = accounts[index - 2];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == accounts.length + 1 ? 0 : 12,
              ),
              child: _AccountRow(
                account: account,
                balance: design.money(account.currentBalance, visible),
                onEdit: () => _openForm(account),
              ),
            );
          },
        );
      }),
    );
  }
}

class _AccountSummary extends StatelessWidget {
  const _AccountSummary({
    required this.balance,
    required this.visible,
    required this.active,
    required this.inactive,
    required this.refreshedAt,
    required this.onVisibilityChanged,
  });

  final String balance;
  final bool visible;
  final int active;
  final int inactive;
  final DateTime? refreshedAt;
  final VoidCallback onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    const section = FinanceSection.accounts;
    final fill = design.dark
        ? section.container(design)
        : section.accent(design);
    final ink = design.dark
        ? section.onContainer(design)
        : section.onAccent(design);
    return Container(
      decoration: design.panel(
        radius: 20,
        color: fill,
        outlined: false,
        shadow: true,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'Saldo total',
                      style: design.label.copyWith(
                        color: ink.withValues(alpha: .9),
                      ),
                    ),
                    Text(
                      balance,
                      style: design.style(
                        32,
                        38,
                        weight: FontWeight.w700,
                        color: ink,
                        spacing: -.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: visible ? 'Ocultar valores' : 'Mostrar valores',
                onPressed: onVisibilityChanged,
                icon: Icon(
                  visible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
                style: IconButton.styleFrom(
                  foregroundColor: ink,
                  backgroundColor: ink.withValues(alpha: .15),
                  minimumSize: const Size.square(40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: ink.withValues(alpha: .2))),
            ),
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              spacing: 8,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '$active ${active == 1 ? 'conta ativa' : 'contas ativas'} • $inactive ${inactive == 1 ? 'inativa' : 'inativas'}',
                    style: design.body.copyWith(
                      color: ink.withValues(alpha: .85),
                    ),
                  ),
                ),
                if (refreshedAt case final date?
                    when DateUtils.isSameDay(date, DateTime.now()))
                  Flexible(
                    child: Text(
                      'Atualizado hoje',
                      textAlign: TextAlign.end,
                      style: design.label.copyWith(color: ink),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.balance,
    required this.onEdit,
  });

  final BankAccountEntity account;
  final String balance;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final design = HomeDesign(context);
    const section = FinanceSection.accounts;
    final active = account.isActive;
    final (icon, type) = switch (account.accountType) {
      AccountType.checking => (
        Icons.account_balance_outlined,
        'Conta corrente',
      ),
      AccountType.savings => (Icons.savings_outlined, 'Poupança'),
      AccountType.wallet => (Icons.account_balance_wallet_outlined, 'Carteira'),
      AccountType.investment => (Icons.trending_up, 'Investimento'),
      AccountType.other => (Icons.folder_outlined, 'Outro'),
    };
    final (iconFill, iconInk) = active
        ? (section.container(design), section.onContainer(design))
        : (design.high, design.muted);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: design.panel(color: active ? design.surface : design.low),
      child: Row(
        spacing: 12,
        children: [
          homeIcon(icon, iconFill, iconInk),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: design.title,
                ),
                if (!active)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: design.panel(
                      radius: 99,
                      color: design.high,
                      outlined: false,
                    ),
                    child: Text(
                      'Inativa',
                      style: design.badge.copyWith(color: design.muted),
                    ),
                  ),
                Text(type, style: design.body),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  balance,
                  textAlign: TextAlign.end,
                  style: design.title.copyWith(
                    color: active ? design.ink : design.muted,
                  ),
                ),
                FinanceEditButton(
                  section: section,
                  label: 'Editar conta',
                  onPressed: onEdit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

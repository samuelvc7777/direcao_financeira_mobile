import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/bank_account_entity.dart';

class BankAccountsContent extends StatelessWidget {
  const BankAccountsContent({
    super.key,
    required this.activeAccounts,
    required this.inactiveAccounts,
    required this.onCreatePressed,
    required this.onAccountPressed,
  });

  final List<BankAccountEntity> activeAccounts;
  final List<BankAccountEntity> inactiveAccounts;
  final VoidCallback onCreatePressed;
  final ValueChanged<BankAccountEntity> onAccountPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width < 380
        ? 16.0
        : width < 720
        ? 20.0
        : 28.0;

    return ColoredBox(
      color: colors.background,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            physics: const ClampingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              18,
              horizontalPadding,
              120,
            ),
            children: [
              _AccountsHero(
                accounts: activeAccounts,
                onCreatePressed: onCreatePressed,
              ),
              const SizedBox(height: 20),
              _AccountsSnapshot(accounts: activeAccounts),
              const SizedBox(height: 24),
              _AccountsSection(
                title: 'Contas em operacao',
                subtitle:
                    'Visual mais analitico do seu dinheiro disponivel agora.',
                accounts: activeAccounts,
                emptyTitle: 'Nenhuma conta ativa por aqui',
                emptyMessage:
                    'Crie sua primeira conta para montar o mapa do seu caixa.',
                isInactiveSection: false,
                onCreatePressed: onCreatePressed,
                onAccountPressed: onAccountPressed,
              ),
              if (inactiveAccounts.isNotEmpty) ...[
                const SizedBox(height: 24),
                _AccountsSection(
                  title: 'Arquivo de contas',
                  subtitle:
                      'Itens pausados, preservados para historico e reativacao.',
                  accounts: inactiveAccounts,
                  emptyTitle: '',
                  emptyMessage: '',
                  isInactiveSection: true,
                  onCreatePressed: onCreatePressed,
                  onAccountPressed: onAccountPressed,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountsHero extends StatelessWidget {
  const _AccountsHero({required this.accounts, required this.onCreatePressed});

  final List<BankAccountEntity> accounts;
  final VoidCallback onCreatePressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    final total = accounts.fold<double>(
      0,
      (sum, item) => sum + item.currentBalance,
    );
    final initial = accounts.fold<double>(
      0,
      (sum, item) => sum + item.initialBalance,
    );
    final variation = total - initial;
    final positiveShare = accounts.isEmpty
        ? 0.0
        : accounts.where((item) => item.currentBalance >= 0).length /
              accounts.length;
    final widestCard = accounts.isEmpty
        ? null
        : accounts.reduce(
            (current, next) =>
                current.currentBalance >= next.currentBalance ? current : next,
          );
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Container(
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.onInverseDivider),
      ),
      child: Padding(
        padding: EdgeInsets.all(isWide ? 28 : 22),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: _HeroMainColumn(
                      totalLabel: 'Caixa consolidado',
                      totalValue: currency.format(total),
                      description:
                          'Uma leitura mais forte e executiva das suas contas correntes, reservas e carteiras ativas.',
                      highlightLabel: widestCard?.name ?? 'Sem conta lider',
                      variationLabel: variation >= 0
                          ? 'Crescimento'
                          : 'Reducao',
                      variationValue: currency.format(variation),
                      positiveShare: positiveShare,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 5,
                    child: _HeroSidePanel(
                      initialBalance: currency.format(initial),
                      accountCount: accounts.length,
                      dominantType: _dominantTypeLabel(accounts),
                      onCreatePressed: onCreatePressed,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroMainColumn(
                    totalLabel: 'Caixa consolidado',
                    totalValue: currency.format(total),
                    description:
                        'Uma leitura mais forte e executiva das suas contas correntes, reservas e carteiras ativas.',
                    highlightLabel: widestCard?.name ?? 'Sem conta lider',
                    variationLabel: variation >= 0 ? 'Crescimento' : 'Reducao',
                    variationValue: currency.format(variation),
                    positiveShare: positiveShare,
                  ),
                  const SizedBox(height: 18),
                  _HeroSidePanel(
                    initialBalance: currency.format(initial),
                    accountCount: accounts.length,
                    dominantType: _dominantTypeLabel(accounts),
                    onCreatePressed: onCreatePressed,
                  ),
                ],
              ),
      ),
    );
  }

  String _dominantTypeLabel(List<BankAccountEntity> accounts) {
    if (accounts.isEmpty) return 'Sem perfil dominante';

    final counts = <AccountType, int>{};
    for (final account in accounts) {
      counts.update(
        account.accountType,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }

    final dominant = counts.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
    return dominant.label;
  }
}

class _HeroMainColumn extends StatelessWidget {
  const _HeroMainColumn({
    required this.totalLabel,
    required this.totalValue,
    required this.description,
    required this.highlightLabel,
    required this.variationLabel,
    required this.variationValue,
    required this.positiveShare,
  });

  final String totalLabel;
  final String totalValue;
  final String description;
  final String highlightLabel;
  final String variationLabel;
  final String variationValue;
  final double positiveShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final inversePalette = colors.isDark
        ? AppColorTokens.light
        : AppColorTokens.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            const _HeroTag(icon: AppIcons.blurOn, label: 'Visao premium'),
            _HeroTag(icon: AppIcons.tune, label: highlightLabel),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          totalLabel,
          style: textTheme.titleSmall?.copyWith(
            color: colors.onInverseMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          totalValue,
          style: textTheme.displaySmall?.copyWith(
            color: colors.onInverseSurface,
            fontSize: MediaQuery.of(context).size.width >= 600 ? 42 : 36,
            fontWeight: FontWeight.w900,
            height: 0.95,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          description,
          style: textTheme.bodyMedium?.copyWith(
            color: colors.onInverseMuted,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _HeroCallout(
                title: variationLabel,
                value: variationValue,
                tone: inversePalette.accentInfo,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HeroCallout(
                title: 'Contas positivas',
                value: '${(positiveShare * 100).round()}%',
                tone: inversePalette.positive,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroSidePanel extends StatelessWidget {
  const _HeroSidePanel({
    required this.initialBalance,
    required this.accountCount,
    required this.dominantType,
    required this.onCreatePressed,
  });

  final String initialBalance;
  final int accountCount;
  final String dominantType;
  final VoidCallback onCreatePressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.onInverseChip,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.onInverseDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Painel tatico',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onInverseMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          _SideMetric(
            label: 'Saldo inicial',
            value: initialBalance,
            icon: AppIcons.flag,
          ),
          const SizedBox(height: 14),
          _SideMetric(
            label: 'Estruturas ativas',
            value: '$accountCount',
            icon: AppIcons.accountTree,
          ),
          const SizedBox(height: 14),
          _SideMetric(
            label: 'Perfil dominante',
            value: dominantType,
            icon: AppIcons.layers,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCreatePressed,
              style: FilledButton.styleFrom(
                backgroundColor: colors.onInverseSurface,
                foregroundColor: colors.inverseSurface,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.lgAll,
                ),
              ),
              icon: const AppIcon(AppIcons.add),
              label: Text(
                'Criar conta',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.inverseSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountsSnapshot extends StatelessWidget {
  const _AccountsSnapshot({required this.accounts});

  final List<BankAccountEntity> accounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    final total = accounts.fold<double>(
      0,
      (sum, item) => sum + item.currentBalance,
    );
    final wallets = accounts
        .where((item) => item.accountType == AccountType.wallet)
        .length;
    final negativeCount = accounts
        .where((item) => item.currentBalance < 0)
        .length;
    final reserves = accounts
        .where((item) => item.accountType == AccountType.savings)
        .length;

    final items = [
      _SnapshotCardData(
        title: 'Liquidez imediata',
        value: currency.format(total),
        subtitle: 'Soma de todo o saldo ativo',
        icon: AppIcons.waterfallChart,
        color: colors.teal,
        softColor: colors.tealSoft,
      ),
      _SnapshotCardData(
        title: 'Carteiras',
        value: '$wallets',
        subtitle: 'Caixa fisico e valores avulsos',
        icon: AppIcons.walletAlt,
        color: colors.warning,
        softColor: colors.warningSoft,
      ),
      _SnapshotCardData(
        title: 'Reservas',
        value: '$reserves',
        subtitle: 'Contas com perfil de poupanca',
        icon: AppIcons.shieldMoon,
        color: colors.accentInfo,
        softColor: colors.accentInfoSoft,
      ),
      _SnapshotCardData(
        title: 'Em alerta',
        value: '$negativeCount',
        subtitle: 'Contas com saldo abaixo de zero',
        icon: AppIcons.warning,
        color: colors.negative,
        softColor: colors.negativeSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 920
            ? 4
            : constraints.maxWidth >= 580
            ? 2
            : 1;
        final spacing = 14.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items
              .map(
                (item) => SizedBox(
                  width: itemWidth,
                  child: _SnapshotCard(data: item),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _AccountsSection extends StatelessWidget {
  const _AccountsSection({
    required this.title,
    required this.subtitle,
    required this.accounts,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.isInactiveSection,
    required this.onCreatePressed,
    required this.onAccountPressed,
  });

  final String title;
  final String subtitle;
  final List<BankAccountEntity> accounts;
  final String emptyTitle;
  final String emptyMessage;
  final bool isInactiveSection;
  final VoidCallback onCreatePressed;
  final ValueChanged<BankAccountEntity> onAccountPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeading(
            title: title,
            subtitle: subtitle,
            icon: isInactiveSection ? AppIcons.archive : AppIcons.wallet,
            accentColor: isInactiveSection ? colors.textSecondary : colors.teal,
            softColor: isInactiveSection ? colors.surfaceMuted : colors.tealSoft,
          ),
          const SizedBox(height: 18),
          if (accounts.isEmpty)
            _AccountsEmpty(
              title: emptyTitle,
              message: emptyMessage,
              onCreatePressed: onCreatePressed,
            )
          else ...[
            _CashDistribution(accounts: accounts),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 620 ? 2 : 1;
                final spacing = 16.0;
                final cardWidth =
                    (constraints.maxWidth - (spacing * (columns - 1))) /
                    columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: accounts
                      .map(
                        (account) => SizedBox(
                          width: cardWidth,
                          child: _AccountSpotlightCard(
                            account: account,
                            isInactive: isInactiveSection,
                            onTap: () => onAccountPressed(account),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CashDistribution extends StatelessWidget {
  const _CashDistribution({required this.accounts});

  final List<BankAccountEntity> accounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final positiveAccounts =
        accounts.where((item) => item.currentBalance > 0).toList()
          ..sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    final base = positiveAccounts.fold<double>(
      0,
      (sum, item) => sum + item.currentBalance,
    );
    final visibleItems = positiveAccounts.take(4).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribuicao do caixa',
            style: textTheme.titleSmall?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'As maiores posicoes aparecem primeiro para facilitar leitura rapida.',
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (visibleItems.isEmpty)
            Text(
              'Sem valores positivos para distribuir.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            )
          else
            Column(
              children: visibleItems.map((account) {
                final share = base <= 0 ? 0.0 : account.currentBalance / base;
                final color = AppColorTokens.parseEntityHex(
                  account.color,
                  colors.teal,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 104,
                        child: Text(
                          account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadius.pillAll,
                          child: LinearProgressIndicator(
                            minHeight: 10,
                            value: share.clamp(0.0, 1.0),
                            backgroundColor: color.withValues(alpha: 0.12),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(share * 100).round()}%',
                        style: textTheme.bodySmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _AccountSpotlightCard extends StatelessWidget {
  const _AccountSpotlightCard({
    required this.account,
    required this.isInactive,
    required this.onTap,
  });

  final BankAccountEntity account;
  final bool isInactive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final currency = NumberFormat.simpleCurrency(locale: 'pt_BR');
    final accent = AppColorTokens.parseEntityHex(account.color, colors.teal);
    final delta = account.currentBalance - account.initialBalance;
    final isPositive = account.currentBalance >= 0;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: Ink(
        decoration: BoxDecoration(
          color: isInactive ? colors.surfaceSubtle : colors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: isInactive
                ? colors.borderSubtle
                : accent.withValues(alpha: 0.28),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: AppIcon(
                      _iconForType(account.accountType),
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      isInactive
                          ? 'ARQUIVADA'
                          : account.accountType.label.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                account.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                account.bankName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Saldo atual',
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textTertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                currency.format(account.currentBalance),
                style: textTheme.headlineSmall?.copyWith(
                  color: isPositive ? colors.textPrimary : colors.negative,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _MiniInfo(
                      label: 'Inicial',
                      value: currency.format(account.initialBalance),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MiniInfo(
                      label: delta >= 0 ? 'Evolucao' : 'Reducao',
                      value: currency.format(delta),
                      valueColor: delta >= 0
                          ? colors.positive
                          : colors.negative,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountsEmpty extends StatelessWidget {
  const _AccountsEmpty({
    required this.title,
    required this.message,
    required this.onCreatePressed,
  });

  final String title;
  final String message;
  final VoidCallback onCreatePressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          AppIcon(
            AppIcons.wallet,
            size: 44,
            color: colors.teal,
            filled: false,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onCreatePressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.primary,
              side: BorderSide(color: colors.borderSubtle),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            icon: const AppIcon(AppIcons.add),
            label: Text(
              'Criar primeira conta',
              style: textTheme.labelLarge?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.softColor,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: AppRadius.lgAll,
          ),
          child: AppIcon(icon, color: accentColor),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({required this.data});

  final _SnapshotCardData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: data.softColor,
              borderRadius: AppRadius.mdAll,
            ),
            child: AppIcon(data.icon, color: data.color),
          ),
          const SizedBox(height: 16),
          Text(
            data.title,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textTertiary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotCardData {
  const _SnapshotCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.softColor,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color softColor;
}

class _HeroTag extends StatelessWidget {
  const _HeroTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: colors.onInverseChip,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.onInverseDivider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: AppIconSize.sm, color: colors.onInverseSurface),
          const SizedBox(width: 8),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colors.onInverseSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCallout extends StatelessWidget {
  const _HeroCallout({
    required this.title,
    required this.value,
    required this.tone,
  });

  final String title;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.onInverseChip,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.onInverseDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.bodySmall?.copyWith(
              color: colors.onInverseMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: tone,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SideMetric extends StatelessWidget {
  const _SideMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: colors.onInverseChip,
            borderRadius: AppRadius.mdAll,
          ),
          child: AppIcon(
            icon,
            color: colors.onInverseSurface,
            size: 18,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onInverseMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  color: colors.onInverseSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniInfo extends StatelessWidget {
  const _MiniInfo({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colors.textTertiary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: valueColor ?? colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconForType(AccountType type) {
  switch (type) {
    case AccountType.checking:
      return AppIcons.bank;
    case AccountType.savings:
      return AppIcons.savings;
    case AccountType.wallet:
      return AppIcons.walletAlt;
    case AccountType.investment:
      return AppIcons.showChart;
    case AccountType.other:
      return AppIcons.layersClear;
  }
}

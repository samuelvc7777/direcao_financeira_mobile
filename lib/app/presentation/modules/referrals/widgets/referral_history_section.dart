import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../domain/entities/referral_entity.dart';
import '../referrals_controller.dart';

class ReferralHistorySection extends StatelessWidget {
  const ReferralHistorySection({super.key, required this.controller});

  final ReferralsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Indicados'),
          const SizedBox(height: 10),
          if (controller.referrals.isEmpty)
            const _EmptyState(
              icon: AppIcons.groupAdd,
              title: 'Nenhum indicado ainda',
              message: 'Compartilhe seu codigo para comecar a acumular saldo.',
            )
          else
            ...controller.referrals.map(
              (referral) => _ReferralTile(
                referral: referral,
                statusLabel: controller.statusLabel(referral.status),
                amount: controller.formatMoney(referral.rewardCents),
              ),
            ),
          const SizedBox(height: 22),
          const _SectionTitle(title: 'Saques Pix'),
          const SizedBox(height: 10),
          if (controller.withdrawals.isEmpty)
            const _EmptyState(
              icon: AppIcons.pix,
              title: 'Nenhum saque solicitado',
              message: 'Quando houver saldo aprovado, solicite o Pix por aqui.',
            )
          else
            ...controller.withdrawals.map(
              (withdrawal) => _WithdrawalTile(
                withdrawal: withdrawal,
                statusLabel: controller.statusLabel(withdrawal.status),
                amount: controller.formatMoney(withdrawal.amountCents),
              ),
            ),
        ],
      );
    });
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: context.appTextTheme.labelSmall?.copyWith(
        color: context.colors.textSecondary,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _ReferralTile extends StatelessWidget {
  const _ReferralTile({
    required this.referral,
    required this.statusLabel,
    required this.amount,
  });

  final ReferralEntity referral;
  final String statusLabel;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _statusColors(referral.status, context.colors);
    return _HistoryTile(
      icon: AppIcons.personAdd,
      title: referral.referredUserName,
      subtitle: referral.referredUserEmail,
      trailingTitle: amount,
      trailingSubtitle: statusLabel,
      color: fg,
      softColor: bg,
    );
  }
}

class _WithdrawalTile extends StatelessWidget {
  const _WithdrawalTile({
    required this.withdrawal,
    required this.statusLabel,
    required this.amount,
  });

  final PixWithdrawalEntity withdrawal;
  final String statusLabel;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _statusColors(withdrawal.status, context.colors);
    return _HistoryTile(
      icon: AppIcons.pix,
      title: amount,
      subtitle: withdrawal.pixKey,
      trailingTitle: statusLabel,
      trailingSubtitle: 'Saque',
      color: fg,
      softColor: bg,
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailingTitle,
    required this.trailingSubtitle,
    required this.color,
    required this.softColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String trailingTitle;
  final String trailingSubtitle;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: softColor,
            foregroundColor: color,
            child: AppIcon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                trailingTitle,
                style: textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                trailingSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          AppIcon(icon, color: colors.accentInfo, size: 34),
          const SizedBox(height: 10),
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

(Color, Color) _statusColors(String status, AppColorTokens colors) {
  switch (status) {
    case 'approved':
    case 'paid':
      return (colors.positive, colors.positiveSoft);
    case 'rejected':
      return (colors.negative, colors.negativeSoft);
    case 'requested':
    case 'processing':
      return (colors.accentInfo, colors.accentInfoSoft);
    default:
      return (colors.warning, colors.warningSoft);
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../referrals_controller.dart';

class ReferralSummarySection extends StatelessWidget {
  const ReferralSummarySection({
    super.key,
    required this.controller,
    required this.onCopyCode,
    required this.onRequestWithdrawal,
  });

  final ReferralsController controller;
  final VoidCallback onCopyCode;
  final VoidCallback onRequestWithdrawal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Obx(() {
      final summary = controller.summary.value;
      final code = summary?.referralCode ?? '';
      final canRequestWithdrawal = controller.canRequestWithdrawal;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seu codigo',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        code.isEmpty ? 'Carregando...' : code,
                        style: textTheme.headlineMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: code.isEmpty ? null : onCopyCode,
                      icon: const AppIcon(AppIcons.copy),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: canRequestWithdrawal ? onRequestWithdrawal : null,
                  icon: const AppIcon(AppIcons.pix),
                  label: const Text('Solicitar saque'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.positive,
                    foregroundColor: colors.onPositive,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Saque minimo: ${controller.minimumWithdrawalLabel}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BalanceTile(
                  label: 'Pendente',
                  value: controller.formatMoney(summary?.pendingCents ?? 0),
                  color: colors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BalanceTile(
                  label: 'Aprovado',
                  value: controller.formatMoney(summary?.approvedCents ?? 0),
                  color: colors.positive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BalanceTile(
                  label: 'Pago',
                  value: controller.formatMoney(summary?.paidCents ?? 0),
                  color: colors.accentInfo,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BalanceTile(
                  label: 'Indicados',
                  value: '${summary?.totalReferrals ?? 0}',
                  color: colors.purple,
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

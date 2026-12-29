import 'package:flutter/material.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../widgets/app_loading_indicator.dart';
import 'ride_details_models.dart';

/// Badge visual de status da corrida com ponto colorido e borda semantica.
class RideStatusBadge extends StatelessWidget {
  const RideStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final RideStatusData status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.15),
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: status.color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: context.appTextTheme.labelMedium?.copyWith(
              color: status.color,
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botao circular com alto contraste sobre o header hero.
class RideGlassBackButton extends StatelessWidget {
  const RideGlassBackButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colors.onInverseChip,
          shape: BoxShape.circle,
          border: Border.all(color: colors.onInverseDivider, width: 1),
        ),
        child: AppIcon(
          AppIcons.arrowBackIos,
          color: colors.onInverseSurface,
          size: 18,
        ),
      ),
    );
  }
}

/// Label de secao com icone e texto em uppercase.
class RideSectionLabel extends StatelessWidget {
  const RideSectionLabel({
    super.key,
    required this.label,
    required this.icon,
    required this.isDark,
  });

  final String label;
  final IconData icon;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final labelColor = context.colors.textSecondary;
    return Row(
      children: [
        AppIcon(icon, size: 16, color: labelColor),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: context.appTextTheme.labelSmall?.copyWith(
            color: labelColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Divider sutil adaptado ao tema dark/light.
class RideCardDivider extends StatelessWidget {
  const RideCardDivider({super.key, required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, color: context.colors.borderSubtle);
  }
}

/// BoxDecoration padronizada para cards internos.
BoxDecoration rideCardDecoration(AppColorTokens colors) {
  return BoxDecoration(
    color: colors.surface,
    borderRadius: AppRadius.lgAll,
    border: Border.all(color: colors.borderSubtle, width: 1),
  );
}

/// Barra de acoes fixa no bottom: Cancelar | Finalizar.
/// Deve ser colocada fora do scroll, fixada na base da tela.
class RideBottomActionBar extends StatelessWidget {
  const RideBottomActionBar({
    super.key,
    required this.onCancel,
    required this.onFinish,
    this.isLoading = false,
  });

  final ValueChanged<String> onCancel;
  final ValueChanged<RidePaymentOption> onFinish;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = colors.isDark;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.borderSubtle, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: _ActionButton(
                  label: 'Cancelar corrida',
                  icon: AppIcons.close,
                  color: colors.negative,
                  foregroundColor: colors.onNegative,
                  isOutlined: false,
                  isLoading: isLoading,
                  onTap: () => _showCancelDialog(context, isDark: isDark),
                ),
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: _ActionButton(
                  label: 'Finalizar corrida',
                  icon: AppIcons.check,
                  color: colors.positive,
                  foregroundColor: colors.onPositive,
                  isOutlined: false,
                  isLoading: isLoading,
                  onTap: () =>
                      _showPaymentMethodDialog(context, isDark: isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCancelDialog(
    BuildContext context, {
    required bool isDark,
  }) async {
    final reason = await showDialog<String>(
      context: context,
      barrierColor: context.colors.scrim,
      builder: (ctx) => _CancelDialog(isDark: isDark),
    );
    if (reason != null && reason.isNotEmpty) {
      onCancel(reason);
    }
  }

  Future<void> _showPaymentMethodDialog(
    BuildContext context, {
    required bool isDark,
  }) async {
    final outerColors = context.colors;
    final selectedOption = await showDialog<RidePaymentOption>(
      context: context,
      barrierColor: outerColors.scrim,
      builder: (ctx) {
        final colors = ctx.colors;
        final textTheme = ctx.appTextTheme;
        return Dialog(
          backgroundColor: colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 40,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header flat de alto contraste ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.inverseSurface,
                    borderRadius: AppRadius.sheetTop,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.onInverseChip,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          AppIcons.payments,
                          color: colors.onInverseSurface,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Forma de pagamento',
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.onInverseSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Como o passageiro pagou?',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onInverseMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Opções de pagamento ──
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ...RidePaymentOption.all.map(
                        (option) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: colors.transparent,
                            child: InkWell(
                              onTap: () => Navigator.of(ctx).pop(option),
                              borderRadius: AppRadius.mdAll,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceSubtle,
                                  borderRadius: AppRadius.mdAll,
                                  border: Border.all(
                                    color: colors.borderSubtle,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceMuted,
                                        borderRadius: AppRadius.smAll,
                                      ),
                                      child: AppIcon(
                                        option.icon,
                                        color: colors.primary,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      option.label,
                                      style: textTheme.labelLarge?.copyWith(
                                        color: colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    AppIcon(
                                      AppIcons.chevronRight,
                                      color: colors.textTertiary,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // ── Botão Voltar ──
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.mdAll,
                            ),
                          ),
                          child: Text(
                            'Voltar',
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selectedOption != null) {
      onFinish(selectedOption);
    }
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.foregroundColor,
    required this.isOutlined,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color foregroundColor;
  final bool isOutlined;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final contentColor = isOutlined ? color : foregroundColor;

    return Material(
      color: colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: AppRadius.mdAll,
        child: AnimatedContainer(
          duration: AppMotion.normal,
          height: 48,
          decoration: BoxDecoration(
            color: isOutlined ? colors.transparent : color,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: color, width: 1.5),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? AppLoadingIndicator(
                  size: AppLoadingSize.compact,
                  accentColor: contentColor,
                  onDark: !isOutlined && !colors.isDark,
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIcon(icon, size: 18, color: contentColor),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: context.appTextTheme.labelLarge?.copyWith(
                        color: contentColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Dialog de cancelamento com motivos pré-definidos e campo livre.
class _CancelDialog extends StatefulWidget {
  const _CancelDialog({required this.isDark});
  final bool isDark;

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  static const _presetReasons = [
    'Passageiro cancelou',
    'Endereço errado',
    'Problema com o app',
  ];

  String? _selectedReason;
  bool _isCustom = false;
  final _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  String get _effectiveReason =>
      _isCustom ? _customController.text.trim() : (_selectedReason ?? '');

  bool get _canConfirm => _effectiveReason.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Dialog(
      backgroundColor: colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header negativo ──────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.negative,
                borderRadius: AppRadius.sheetTop,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.onNegative.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: AppIcon(
                      AppIcons.warning,
                      color: colors.onNegative,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cancelar corrida',
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onNegative,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Selecione o motivo do cancelamento',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onNegative.withValues(alpha: 0.78),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // ── Conteúdo ─────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (ctx, setLocal) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── 3 chips de motivos ──
                        ..._presetReasons.map(
                          (reason) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GestureDetector(
                              onTap: () => setLocal(() {
                                _selectedReason = reason;
                                _isCustom = false;
                              }),
                              child: AnimatedContainer(
                                duration: AppMotion.fast,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedReason == reason && !_isCustom
                                      ? colors.negativeSoft
                                      : colors.surfaceSubtle,
                                  borderRadius: AppRadius.mdAll,
                                  border: Border.all(
                                    color:
                                        _selectedReason == reason && !_isCustom
                                        ? colors.negative
                                        : colors.borderSubtle,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    AnimatedContainer(
                                      duration: AppMotion.fast,
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color:
                                            _selectedReason == reason &&
                                                !_isCustom
                                            ? colors.negative
                                            : colors.transparent,
                                        border: Border.all(
                                          color:
                                              _selectedReason == reason &&
                                                  !_isCustom
                                              ? colors.negative
                                              : colors.textTertiary,
                                          width: 2,
                                        ),
                                      ),
                                      child:
                                          _selectedReason == reason &&
                                              !_isCustom
                                          ? AppIcon(
                                              AppIcons.check,
                                              size: 11,
                                              color: colors.onNegative,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      reason,
                                      style: textTheme.labelLarge?.copyWith(
                                        color:
                                            _selectedReason == reason &&
                                                !_isCustom
                                            ? colors.onNegativeSoft
                                            : colors.textPrimary,
                                        fontSize: 14,
                                        fontWeight:
                                            _selectedReason == reason &&
                                                !_isCustom
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // ── Outro motivo chip ──
                        GestureDetector(
                          onTap: () => setLocal(() {
                            _isCustom = true;
                            _selectedReason = null;
                          }),
                          child: AnimatedContainer(
                            duration: AppMotion.fast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: _isCustom
                                  ? colors.negativeSoft
                                  : colors.surfaceSubtle,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(
                                color: _isCustom
                                    ? colors.negative
                                    : colors.borderSubtle,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: AppMotion.fast,
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _isCustom
                                        ? colors.negative
                                        : colors.transparent,
                                    border: Border.all(
                                      color: _isCustom
                                          ? colors.negative
                                          : colors.textTertiary,
                                      width: 2,
                                    ),
                                  ),
                                  child: _isCustom
                                      ? AppIcon(
                                          AppIcons.check,
                                          size: 11,
                                          color: colors.onNegative,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Outro motivo',
                                  style: textTheme.labelLarge?.copyWith(
                                    color: _isCustom
                                        ? colors.onNegativeSoft
                                        : colors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: _isCustom
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // ── Campo livre (visível só se Outro motivo) ──
                        AnimatedSize(
                          duration: AppMotion.normal,
                          curve: AppMotion.standard,
                          child: _isCustom
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: TextField(
                                    controller: _customController,
                                    onChanged: (_) => setLocal(() {}),
                                    autofocus: true,
                                    maxLines: 2,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: colors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Descreva o motivo...',
                                      hintStyle: textTheme.bodyMedium?.copyWith(
                                        color: colors.textTertiary,
                                        fontSize: 14,
                                      ),
                                      filled: true,
                                      fillColor: colors.surfaceSubtle,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: AppRadius.mdAll,
                                        borderSide: BorderSide(
                                          color: colors.negative.withValues(
                                            alpha: 0.4,
                                          ),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: AppRadius.mdAll,
                                        borderSide: BorderSide(
                                          color: colors.negative.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: AppRadius.mdAll,
                                        borderSide: BorderSide(
                                          color: colors.negative,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 16),

                        // ── Botão confirmar ──
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _canConfirm
                                ? () => Navigator.of(ctx).pop(_effectiveReason)
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.negative,
                              foregroundColor: colors.onNegative,
                              disabledBackgroundColor: colors.negative
                                  .withValues(alpha: 0.3),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                              ),
                            ),
                            child: Text(
                              'Confirmar cancelamento',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.onNegative,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // ── Botão Voltar ──
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.mdAll,
                              ),
                            ),
                            child: Text(
                              'Voltar',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ), // SingleChildScrollView
            ), // Flexible
          ],
        ),
      ),
    );
  }
}

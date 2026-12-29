import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_color_tokens.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/utils/responsive.dart';
import '../../widgets/app_loading_indicator.dart';
import '../../widgets/custom_app_bar.dart';
import 'add_ride_controller.dart';
import 'widgets/address_autocomplete_field.dart';

class AddRideView extends GetView<AddRideController> {
  const AddRideView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const CustomAppBar(
        title: 'Adicionar corrida',
        subtitle: 'Cadastro manual no historico',
        leadingIcon: AppIcons.addRoad,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            12,
            Responsive.hp(context, 4.5).clamp(16.0, 24.0),
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          icon: AppIcons.apps,
                          title: 'Plataforma',
                          subtitle: 'Selecione onde a corrida aconteceu',
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 94,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _platformOptions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final option = _platformOptions[index];
                              return Obx(() {
                                final isSelected =
                                    controller.selectedPlatform.value ==
                                    option.label;
                                return _PlatformCard(
                                  option: option,
                                  isSelected: isSelected,
                                  onTap: () =>
                                      controller.selectedPlatform.value =
                                          option.label,
                                );
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          icon: AppIcons.editNote,
                          title: 'Dados da corrida',
                          subtitle: 'Preencha as informacoes principais',
                        ),
                        const SizedBox(height: 20),
                        _RideInputField(
                          controller: controller.passengerController,
                          label: 'Nome do passageiro',
                          hint: 'Opcional',
                          icon: AppIcons.person,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _RideInputField(
                          controller: controller.ratingController,
                          label: 'Nota do passageiro',
                          hint: 'Ex: 4,8',
                          icon: AppIcons.star,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _RideInputField(
                          controller: controller.amountController,
                          label: 'Valor da corrida',
                          hint: 'R\$ 0,00',
                          icon: AppIcons.money,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            CurrencyTextInputFormatter.currency(
                              locale: 'pt_BR',
                              symbol: 'R\$',
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Forma de pagamento',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.textPrimary,
                            fontSize: Responsive.sp(
                              context,
                              14,
                            ).clamp(13.0, 15.0),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Obx(
                          () => Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _paymentMethodOptions.map((option) {
                              final isSelected =
                                  controller.selectedPaymentMethod.value ==
                                  option.label;
                              return _SelectableChip(
                                option: option,
                                isSelected: isSelected,
                                onTap: () =>
                                    controller.selectedPaymentMethod.value =
                                        option.label,
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          icon: AppIcons.route,
                          title: 'Rota',
                          subtitle: 'Origem, paradas e destino',
                        ),
                        const SizedBox(height: 20),
                        AddressAutocompleteField(
                          controller: controller.originController,
                          label: 'Endereco de origem',
                          hint: 'Digite o ponto de partida',
                          icon: AppIcons.myLocation,
                          searchSuggestions:
                              controller.searchAddressSuggestions,
                          textInputAction: TextInputAction.next,
                        ),
                        Obx(
                          () => Column(
                            children: [
                              for (
                                var i = 0;
                                i < controller.stopControllers.length;
                                i++
                              ) ...[
                                const SizedBox(height: 14),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: AddressAutocompleteField(
                                        controller:
                                            controller.stopControllers[i],
                                        label: 'Parada ${i + 1}',
                                        hint: 'Digite uma parada intermediaria',
                                        icon: AppIcons.flag,
                                        searchSuggestions:
                                            controller.searchAddressSuggestions,
                                        textInputAction: TextInputAction.next,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: IconButton(
                                        onPressed: () =>
                                            controller.removeStop(i),
                                        icon: AppIcon(
                                          AppIcons.removeCircle,
                                          color: colors.negative,
                                        ),
                                        tooltip: 'Remover parada',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: controller.addStop,
                            icon: const AppIcon(AppIcons.addLocation),
                            label: const Text('Adicionar parada'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        AddressAutocompleteField(
                          controller: controller.destinationController,
                          label: 'Endereco de destino',
                          hint: 'Digite o ponto final',
                          icon: AppIcons.location,
                          searchSuggestions:
                              controller.searchAddressSuggestions,
                          textInputAction: TextInputAction.next,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _EstimateCard(controller: controller),
                  const SizedBox(height: 24),
                  Obx(
                    () => SizedBox(
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: controller.isSubmitting.value
                            ? null
                            : controller.saveRide,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          disabledBackgroundColor: colors.primary.withValues(
                            alpha: 0.5,
                          ),
                          elevation: 0,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.lgAll,
                          ),
                        ),
                        icon: controller.isSubmitting.value
                            ? AppLoadingIndicator(
                                size: AppLoadingSize.compact,
                                accentColor: colors.onPrimary,
                                onDark: !colors.isDark,
                              )
                            : const AppIcon(AppIcons.save),
                        label: Text(
                          controller.isSubmitting.value
                              ? 'SALVANDO...'
                              : 'SALVAR CORRIDA',
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.onPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.controller});

  final AddRideController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.tealSoft,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppIcon(AppIcons.car, color: colors.teal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimativa da viagem',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.textPrimary,
                        fontSize: Responsive.sp(context, 16).clamp(15.0, 18.0),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Calcule pela rota ou ajuste manualmente',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: Responsive.sp(context, 12).clamp(11.0, 13.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Obx(() {
            final isEstimating = controller.isEstimatingRoute.value;
            final providerLabel = controller.routeProviderLabel.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: isEstimating ? null : controller.estimateRoute,
                  icon: isEstimating
                      ? AppLoadingIndicator(
                          size: AppLoadingSize.compact,
                          accentColor: colors.primary,
                          onDark: false,
                        )
                      : const AppIcon(AppIcons.route),
                  label: Text(
                    isEstimating ? 'Calculando rota...' : 'Calcular km e tempo',
                  ),
                ),
                if (providerLabel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      providerLabel,
                      textAlign: TextAlign.right,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            );
          }),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _RideInputField(
                  controller: controller.distanceKmController,
                  label: 'Distancia (km)',
                  hint: 'Ex: 12,4',
                  icon: AppIcons.straighten,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RideInputField(
                  controller: controller.durationMinutesController,
                  label: 'Duracao (min)',
                  hint: 'Ex: 32',
                  icon: AppIcons.schedule,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller.distanceKmController,
            builder: (context, value, child) {
              return ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller.durationMinutesController,
                builder: (context, durationValue, durationChild) {
                  return Column(
                    children: [
                      _EstimateLine(
                        icon: AppIcons.straighten,
                        label: 'Distancia',
                        value: controller.estimatedDistanceLabel,
                      ),
                      const SizedBox(height: 10),
                      _EstimateLine(
                        icon: AppIcons.schedule,
                        label: 'Tempo estimado',
                        value: controller.estimatedDurationLabel,
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EstimateLine extends StatelessWidget {
  const _EstimateLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        AppIcon(icon, size: 18, color: colors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colors.textSecondary,
              fontSize: Responsive.sp(context, 13).clamp(12.0, 14.0),
            ),
          ),
        ),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(
            color: colors.textPrimary,
            fontSize: Responsive.sp(context, 14).clamp(13.0, 16.0),
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _RideInputField extends StatelessWidget {
  const _RideInputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textTertiary),
        prefixIcon: AppIcon(icon, color: colors.textSecondary),
        filled: true,
        fillColor: colors.surfaceMuted,
        border: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: colors.borderStrong, width: 1.4),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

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
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.surfaceMuted,
            borderRadius: AppRadius.mdAll,
          ),
          child: AppIcon(icon, color: colors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  color: colors.textPrimary,
                  fontSize: Responsive.sp(context, 17).clamp(16.0, 19.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                  fontSize: Responsive.sp(context, 12).clamp(11.0, 13.0),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlatformCard extends StatelessWidget {
  const _PlatformCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final _ChoiceOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final accent = option.color(colors);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        width: 92,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.14)
              : colors.surfaceMuted,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: isSelected ? accent : colors.borderSubtle,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(option.icon, color: accent, size: 24),
            const SizedBox(height: 8),
            Text(
              option.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: colors.textPrimary,
                fontSize: Responsive.sp(context, 11).clamp(10.0, 12.0),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final _ChoiceOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.appTextTheme;
    final accent = option.color(colors);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.14)
              : colors.surfaceMuted,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isSelected ? accent : colors.borderSubtle,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(option.icon, size: 18, color: accent),
            const SizedBox(width: 8),
            Text(
              option.label,
              style: textTheme.labelLarge?.copyWith(
                color: colors.textPrimary,
                fontSize: Responsive.sp(context, 13).clamp(12.0, 14.0),
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ChoiceColorRole { primary, positive, warning, teal, purple, accentInfo }

class _ChoiceOption {
  const _ChoiceOption({
    required this.label,
    required this.icon,
    required this.colorRole,
  });

  final String label;
  final IconData icon;
  final _ChoiceColorRole colorRole;

  Color color(AppColorTokens colors) => switch (colorRole) {
    _ChoiceColorRole.primary => colors.primary,
    _ChoiceColorRole.positive => colors.positive,
    _ChoiceColorRole.warning => colors.warning,
    _ChoiceColorRole.teal => colors.teal,
    _ChoiceColorRole.purple => colors.purple,
    _ChoiceColorRole.accentInfo => colors.accentInfo,
  };
}

const List<_ChoiceOption> _platformOptions = [
  _ChoiceOption(
    label: 'Uber',
    icon: AppIcons.taxi,
    colorRole: _ChoiceColorRole.primary,
  ),
  _ChoiceOption(
    label: '99',
    icon: AppIcons.carFilled,
    colorRole: _ChoiceColorRole.warning,
  ),
  _ChoiceOption(
    label: 'Indrive',
    icon: AppIcons.altRoute,
    colorRole: _ChoiceColorRole.positive,
  ),
  _ChoiceOption(
    label: 'Particular',
    icon: AppIcons.personPinCircle,
    colorRole: _ChoiceColorRole.teal,
  ),
];

const List<_ChoiceOption> _paymentMethodOptions = [
  _ChoiceOption(
    label: 'Dinheiro',
    icon: AppIcons.payments,
    colorRole: _ChoiceColorRole.positive,
  ),
  _ChoiceOption(
    label: 'Credito',
    icon: AppIcons.creditCard,
    colorRole: _ChoiceColorRole.teal,
  ),
  _ChoiceOption(
    label: 'Debito',
    icon: AppIcons.creditCardOff,
    colorRole: _ChoiceColorRole.warning,
  ),
  _ChoiceOption(
    label: 'Pix',
    icon: AppIcons.qrCode,
    colorRole: _ChoiceColorRole.purple,
  ),
  _ChoiceOption(
    label: 'Voucher',
    icon: AppIcons.cardGiftcard,
    colorRole: _ChoiceColorRole.accentInfo,
  ),
];

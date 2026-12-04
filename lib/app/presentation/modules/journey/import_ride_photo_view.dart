import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/ride_entity.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import 'import_ride_photo_controller.dart';
import 'widgets/ride_details_models.dart';

class ImportRidePhotoView extends GetView<ImportRidePhotoController> {
  const ImportRidePhotoView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: const CustomAppBar(
        title: 'Importar print',
        subtitle: 'Distância e duração da corrida',
        leadingIcon: Icons.document_scanner_outlined,
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : Material(
              color: colors.surface,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: SizedBox(
                      width: double.infinity,
                      child: Obx(
                        () => FilledButton.icon(
                          onPressed:
                              controller.isSaving.value ||
                                  controller.isReadingImage.value
                              ? null
                              : controller.saveRide,
                          icon: const Icon(Icons.check_rounded),
                          label: Text(controller.saveButtonLabel),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 52),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 632),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                _buildImageCard(context),
                const SizedBox(height: 16),
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionTitle(
                        icon: Icons.straighten_rounded,
                        title: 'Medidas da corrida',
                        subtitle: 'Confira a leitura ou digite os valores.',
                      ),
                      const SizedBox(height: 16),
                      _MeasureFields(
                        distance: controller.distanceKmController,
                        duration: controller.durationMinutesController,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Até o embarque · opcional',
                        style: context.theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      _MeasureFields(
                        distance: controller.pickupDistanceKmController,
                        duration: controller.pickupDurationMinutesController,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionTitle(
                        icon: Icons.receipt_long_outlined,
                        title: 'Dados do lançamento',
                        subtitle: 'Informe o valor e a forma de pagamento.',
                      ),
                      const SizedBox(height: 12),
                      Obx(
                        () => _PlatformSelector(
                          selectedPlatform: controller.selectedPlatform.value,
                          onSelected: (platform) =>
                              controller.selectedPlatform.value = platform,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: controller.amountController,
                        label: 'Valor da corrida',
                        hint: r'R$ 0,00',
                        icon: Icons.attach_money_rounded,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          CurrencyTextInputFormatter.currency(
                            locale: 'pt_BR',
                            symbol: r'R$',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Obx(
                        () => _PaymentMethodSelector(
                          selectedOption:
                              controller.selectedPaymentOption.value,
                          onSelected: (option) =>
                              controller.selectedPaymentOption.value = option,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 8),
                        title: const Text('Dados do passageiro'),
                        children: [
                          CustomTextField(
                            controller: controller.passengerController,
                            label: 'Nome',
                            hint: 'Opcional',
                            icon: Icons.person_outline_rounded,
                            textCapitalization: TextCapitalization.words,
                          ),
                          const SizedBox(height: 10),
                          CustomTextField(
                            controller: controller.passengerRatingController,
                            label: 'Nota',
                            hint: 'Opcional',
                            icon: Icons.star_outline_rounded,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9,.]'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Obx(
                        () => _InfoPill(
                          icon: Icons.schedule_rounded,
                          label: controller.parsedDateTimeLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Obx(() {
                  controller.totalsRevision.value;
                  return _RideTotalsPreview(
                    totalDistance: controller.totalDistanceLabel,
                    totalDuration: controller.totalDurationLabel,
                    gainPerKm: '${controller.gainPerKmLabel}/km',
                    gainPerHour: '${controller.gainPerHourLabel}/h',
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageCard(BuildContext context) {
    final colors = context.theme.colorScheme;
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final image = controller.selectedImageFile;
            final isReading = controller.isReadingImage.value;
            final status = controller.readingStatus.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (image == null) ...[
                        Icon(
                          Icons.document_scanner_outlined,
                          color: colors.onPrimaryContainer,
                          size: 32,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Selecione o print da corrida',
                          style: context.theme.textTheme.titleLarge?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Use uma imagem em que os km e os minutos apareçam.',
                          style: TextStyle(color: colors.onPrimaryContainer),
                        ),
                      ] else
                        Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              image,
                              height: 156,
                              fit: BoxFit.contain,
                              semanticLabel: 'Prévia do print selecionado',
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: isReading || controller.isSaving.value
                            ? null
                            : controller.pickImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          image == null
                              ? 'Escolher na galeria'
                              : 'Trocar print',
                        ),
                      ),
                    ],
                  ),
                ),
                if (isReading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Lendo distância e duração',
                  ),
                ],
                if (status != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      status,
                      style: context.theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ],
            );
          }),
          const SizedBox(height: 8),
          Obx(() {
            final selected = controller.selectedRide.value != null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextButton.icon(
                  onPressed:
                      controller.isLoadingRides.value ||
                          controller.isReadingImage.value ||
                          controller.isSaving.value
                      ? null
                      : () => _openRideSelector(context),
                  icon: const Icon(Icons.history_rounded),
                  label: Text(
                    controller.isLoadingRides.value
                        ? 'Buscando corridas…'
                        : selected
                        ? 'Trocar corrida vinculada'
                        : 'Vincular a uma corrida existente',
                  ),
                ),
                if (selected)
                  _SelectedRideSummary(
                    label: controller.selectedRideLabel,
                    hasSelection: true,
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Future<void> _openRideSelector(BuildContext context) async {
    await controller.loadAvailableRides();
    if (!context.mounted) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RideSelectorSheet(
        rides: controller.availableRides,
        selectedRide: controller.selectedRide.value,
        onSelected: (ride) {
          controller.selectRide(ride);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

class _SelectedRideSummary extends StatelessWidget {
  const _SelectedRideSummary({required this.label, required this.hasSelection});

  final String label;
  final bool hasSelection;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: hasSelection
            ? AppColors.emerald.withValues(alpha: 0.12)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasSelection
              ? AppColors.emerald.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasSelection
                ? Icons.check_circle_outline_rounded
                : Icons.radio_button_unchecked_rounded,
            color: hasSelection
                ? AppColors.emerald
                : colorScheme.onSurfaceVariant,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hasSelection
                    ? AppColors.emerald
                    : colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RideSelectorSheet extends StatelessWidget {
  const _RideSelectorSheet({
    required this.rides,
    required this.selectedRide,
    required this.onSelected,
  });

  final List<RideEntity> rides;
  final RideEntity? selectedRide;
  final ValueChanged<RideEntity> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 720),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                child: _SectionTitle(
                  icon: Icons.directions_car_filled_outlined,
                  title: 'Selecionar corrida',
                  subtitle: 'Mais recentes primeiro',
                ),
              ),
              Flexible(
                child: rides.isEmpty
                    ? const _RideSelectorEmptyState()
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                        itemBuilder: (context, index) {
                          final ride = rides[index];
                          return _RideSelectorTile(
                            ride: ride,
                            isSelected: selectedRide?.id == ride.id,
                            onTap: () => onSelected(ride),
                          );
                        },
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemCount: rides.length,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RideSelectorEmptyState extends StatelessWidget {
  const _RideSelectorEmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      child: Text(
        'Nenhuma corrida encontrada.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RideSelectorTile extends StatelessWidget {
  const _RideSelectorTile({
    required this.ride,
    required this.isSelected,
    required this.onTap,
  });

  final RideEntity ride;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.royalBlue.withValues(alpha: 0.12)
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? AppColors.royalBlue
                  : colorScheme.outlineVariant,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? AppColors.royalBlue
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ride.date} ${ride.time} - ${_formatRideCents(ride.grossValueCents)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ride.passenger} · ${ride.totalKm.toStringAsFixed(1).replaceAll('.', ',')} km · ${ride.durationMinutes} min',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatRideCents(int cents) {
  final value = cents / 100;
  return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
}

class _MeasureFields extends StatelessWidget {
  const _MeasureFields({required this.distance, required this.duration});

  final TextEditingController distance;
  final TextEditingController duration;

  @override
  Widget build(BuildContext context) {
    final distanceField = CustomTextField(
      controller: distance,
      label: 'Distância (km)',
      hint: 'Ex. 8,5',
      icon: Icons.straighten_rounded,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
    );
    final durationField = CustomTextField(
      controller: duration,
      label: 'Duração (min)',
      hint: 'Ex. 18',
      icon: Icons.timer_outlined,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 250 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            children: [
              distanceField,
              const SizedBox(height: 10),
              durationField,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: distanceField),
            const SizedBox(width: 12),
            Expanded(child: durationField),
          ],
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Material(
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Row(
      children: [
        Icon(icon, color: AppColors.royalBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                  fontSize: Responsive.sp(context, 17).clamp(16.0, 19.0),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.royalBlue.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.royalBlue, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.royalBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformSelector extends StatelessWidget {
  const _PlatformSelector({
    required this.selectedPlatform,
    required this.onSelected,
  });

  final String selectedPlatform;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final platforms = {
      ...ImportRidePhotoController.platforms,
      selectedPlatform,
    };

    return _ChoiceGrid(
      label: 'Plataforma',
      tiles: [
        for (final platform in platforms)
          _ChoiceTile(
            label: platform == 'MeLevaSJ' ? 'Me Leva SJ' : platform,
            icon: switch (platform) {
              'Uber' => Icons.directions_car_filled_outlined,
              '99' => Icons.local_taxi_outlined,
              'MoveSJ' => Icons.alt_route_rounded,
              'MeLevaSJ' => Icons.two_wheeler_outlined,
              _ => Icons.directions_car_outlined,
            },
            selected: selectedPlatform == platform,
            onTap: () => onSelected(platform),
          ),
      ],
    );
  }
}

class _PaymentMethodSelector extends StatelessWidget {
  const _PaymentMethodSelector({
    required this.selectedOption,
    required this.onSelected,
  });

  final RidePaymentOption? selectedOption;
  final ValueChanged<RidePaymentOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return _ChoiceGrid(
      label: 'Forma de pagamento',
      tiles: [
        for (final option in RidePaymentOption.all)
          _ChoiceTile(
            label: option == RidePaymentOption.creditOrDebitCard
                ? 'Cartão'
                : option.label,
            icon: option.icon,
            selected: selectedOption?.code == option.code,
            onTap: () => onSelected(option),
          ),
      ],
    );
  }
}

class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({required this.label, required this.tiles});

  final String label;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: context.theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        for (var index = 0; index < tiles.length; index += 2) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: tiles[index]),
              const SizedBox(width: 8),
              Expanded(
                child: index + 1 < tiles.length
                    ? tiles[index + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 1.5 : 1,
      ),
    );

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.primary
                            : colors.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        size: 17,
                        color: selected
                            ? colors.onPrimary
                            : colors.onPrimaryContainer,
                      ),
                    ),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: colors.onPrimaryContainer,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: context.theme.textTheme.labelLarge?.copyWith(
                    color: selected
                        ? colors.onPrimaryContainer
                        : colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RideTotalsPreview extends StatelessWidget {
  const _RideTotalsPreview({
    required this.totalDistance,
    required this.totalDuration,
    required this.gainPerKm,
    required this.gainPerHour,
  });

  final String totalDistance;
  final String totalDuration;
  final String gainPerKm;
  final String gainPerHour;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.royalBlue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.royalBlue.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumo da corrida',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _RideTotalChip(
                icon: Icons.straighten_rounded,
                label: totalDistance,
              ),
              _RideTotalChip(icon: Icons.timer_outlined, label: totalDuration),
              _RideTotalChip(icon: Icons.trending_up_rounded, label: gainPerKm),
              _RideTotalChip(icon: Icons.speed_rounded, label: gainPerHour),
            ],
          ),
        ],
      ),
    );
  }
}

class _RideTotalChip extends StatelessWidget {
  const _RideTotalChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.royalBlue),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';

import '../../../core/config/app_environment.dart';
import '../../../core/maps/map_address_launcher_service.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/services/address_autocomplete_service.dart';
import '../../../data/services/ride_route_estimator.dart';
import '../../../domain/entities/ride_entity.dart';
import '../../../domain/usecases/create_detected_ride_usecase.dart';
import '../../../domain/usecases/ride_status_use_cases.dart';
import '../../widgets/custom_app_bar.dart';
import 'journey_controller.dart';
import 'widgets/address_autocomplete_field.dart';
import 'widgets/ride_details_atoms.dart';
import 'widgets/ride_details_cards.dart';
import 'widgets/ride_details_models.dart';

/// Tela de detalhes de uma corrida.
///
/// Responsabilidade: orquestrar os widgets especialistas.
/// Nao contém logica de negócio nem estilos inline.
class RideDetailsView extends StatefulWidget {
  const RideDetailsView({super.key});

  @override
  State<RideDetailsView> createState() => _RideDetailsViewState();
}

class _RideDetailsViewState extends State<RideDetailsView> {
  late final FinishRideUseCase _finishRideUseCase;
  late final CancelRideUseCase _cancelRideUseCase;
  late final UpdateRideDetailsUseCase _updateRideDetailsUseCase;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _finishRideUseCase = Get.find<FinishRideUseCase>();
    _cancelRideUseCase = Get.find<CancelRideUseCase>();
    _updateRideDetailsUseCase = Get.find<UpdateRideDetailsUseCase>();
  }

  Future<void> _finishRide(
    RideEntity ride,
    RidePaymentOption paymentOption,
  ) async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    final result = await _finishRideUseCase(
      rideId: ride.id,
      paymentMethod: paymentOption.code,
    );
    if (!mounted) return;

    await result.fold<Future<void>>(
      (failure) async {
        setState(() => _isSubmitting = false);
        Get.snackbar(
          'Erro ao finalizar',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (_) async {
        await _refreshJourneyMetrics();
        if (!mounted) return;

        Get.back();
        Get.snackbar(
          'Corrida finalizada',
          'Forma de pagamento salva com sucesso.',
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );
  }

  Future<void> _cancelRide(RideEntity ride, String reason) async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    final result = await _cancelRideUseCase(
      rideId: ride.id,
      cancelReason: reason,
    );
    if (!mounted) return;

    await result.fold<Future<void>>(
      (failure) async {
        setState(() => _isSubmitting = false);
        Get.snackbar(
          'Erro ao cancelar',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (_) async {
        await _refreshJourneyMetrics();
        if (!mounted) return;

        Get.back();
        Get.snackbar(
          'Corrida cancelada',
          'Motivo do cancelamento salvo com sucesso.',
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );
  }

  Future<void> _refreshJourneyMetrics() async {
    if (!Get.isRegistered<JourneyController>()) {
      return;
    }

    await Get.find<JourneyController>().refreshJourneyData(
      silent: true,
      showErrors: false,
    );
  }

  Future<void> _editRide(RideEntity ride) async {
    if (_isSubmitting) return;

    final editedRide = await showModalBottomSheet<RideEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RideEditSheet(ride: ride),
    );

    if (!mounted || editedRide == null) {
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await _updateRideDetailsUseCase(ride: editedRide);
    if (!mounted) return;

    await result.fold<Future<void>>(
      (failure) async {
        setState(() => _isSubmitting = false);
        Get.snackbar(
          'Erro ao editar',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (_) async {
        await _refreshJourneyMetrics();
        if (!mounted) return;

        Get.back();
        Get.snackbar(
          'Corrida atualizada',
          'Passageiro e valor foram atualizados.',
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ride = Get.arguments as RideEntity?;
    final colorScheme = context.theme.colorScheme;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        title: 'Detalhes da Corrida',
        subtitle: 'Resumo da corrida salva',
        leadingIcon: Icons.directions_car_rounded,
        actions: ride == null
            ? null
            : [
                IconButton(
                  onPressed: _isSubmitting ? null : () => _editRide(ride),
                  tooltip: 'Editar corrida',
                  icon: const Icon(Icons.edit_rounded),
                ),
              ],
      ),
      // ── Barra de ações fixa no bottom ────────────────────────────────────
      bottomNavigationBar: ride == null
          ? null
          : ride.status != 'PENDING'
          ? null
          : RideBottomActionBar(
              isLoading: _isSubmitting,
              onCancel: (reason) => _cancelRide(ride, reason),
              onFinish: (paymentOption) => _finishRide(ride, paymentOption),
            ),
      body: ride == null
          ? _RideNotFound(colorScheme: colorScheme)
          : _RideDetailsBody(ride: ride, isDark: isDark),
    );
  }
}

class _RideEditSheet extends StatefulWidget {
  const _RideEditSheet({required this.ride});

  final RideEntity ride;

  @override
  State<_RideEditSheet> createState() => _RideEditSheetState();
}

class _RideEditSheetState extends State<_RideEditSheet> {
  late final TextEditingController _passengerController;
  late final TextEditingController _amountController;
  late final TextEditingController _originController;
  late final TextEditingController _destinationController;
  late final AddressAutocompleteService _addressAutocompleteService;
  late final RideRouteEstimator _routeEstimator;
  bool _isEstimatingRoute = false;
  String _routeProviderLabel = '';
  double _totalKm = 0;
  int _durationMinutes = 0;

  @override
  void initState() {
    super.initState();
    final googleMapsApiKey = Get.isRegistered<AppEnvironment>()
        ? Get.find<AppEnvironment>().googleMapsApiKey
        : null;
    _passengerController = TextEditingController(
      text: widget.ride.passenger == 'Nao informado'
          ? ''
          : widget.ride.passenger,
    );
    _amountController = TextEditingController(
      text: formatRideCurrency(widget.ride.grossValueCents),
    );
    _originController = TextEditingController(text: widget.ride.origin);
    _destinationController = TextEditingController(text: widget.ride.destination);
    _addressAutocompleteService = AddressAutocompleteService(
      googleMapsApiKey: googleMapsApiKey,
    );
    _routeEstimator = RideRouteEstimator(googleMapsApiKey: googleMapsApiKey);
    _totalKm = widget.ride.totalKm;
    _durationMinutes = widget.ride.durationMinutes;
  }

  @override
  void dispose() {
    _passengerController.dispose();
    _amountController.dispose();
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final insets = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Editar corrida',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Edite passageiro, valor e enderecos; depois recalcule a rota.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              _EditField(
                controller: _passengerController,
                label: 'Nome do passageiro',
                icon: Icons.person_outline_rounded,
                hint: 'Opcional',
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              _EditField(
                controller: _amountController,
                label: 'Valor da corrida',
                icon: Icons.attach_money_rounded,
                hint: 'R\$ 0,00',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  CurrencyTextInputFormatter.currency(
                    locale: 'pt_BR',
                    symbol: 'R\$',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AddressAutocompleteField(
                controller: _originController,
                label: 'Endereco de origem',
                hint: 'Digite a origem',
                icon: Icons.my_location_rounded,
                searchSuggestions: _addressAutocompleteService.search,
              ),
              const SizedBox(height: 14),
              AddressAutocompleteField(
                controller: _destinationController,
                label: 'Endereco de destino',
                hint: 'Digite o destino',
                icon: Icons.location_on_outlined,
                searchSuggestions: _addressAutocompleteService.search,
              ),
              const SizedBox(height: 18),
              _RouteEstimateCard(
                totalKm: _totalKm,
                durationMinutes: _durationMinutes,
                routeProviderLabel: _routeProviderLabel,
                isEstimatingRoute: _isEstimatingRoute,
                onEstimateRoute: _estimateRoute,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      child: const Text('Salvar'),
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

  Future<void> _estimateRoute() async {
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();
    if (origin.isEmpty || destination.isEmpty) {
      Get.snackbar(
        'Endereco incompleto',
        'Informe origem e destino para recalcular a rota.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() {
      _isEstimatingRoute = true;
      _routeProviderLabel = 'Calculando rota...';
    });

    try {
      final estimate = await _routeEstimator.estimate(
        originAddress: origin,
        destinationAddress: destination,
      );
      if (!mounted) return;

      if (estimate == null) {
        setState(() {
          _routeProviderLabel = '';
        });
        Get.snackbar(
          'Nao foi possivel calcular',
          'Confira os enderecos e tente novamente.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      setState(() {
        _totalKm = estimate.distanceKm;
        _durationMinutes = estimate.durationMinutes;
        _routeProviderLabel = 'Rota calculada por ${estimate.provider}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isEstimatingRoute = false;
        });
      }
    }
  }

  void _submit() {
    final grossValueCents = _parseCurrencyToCents(_amountController.text);
    if (grossValueCents <= 0) {
      Get.snackbar(
        'Valor invalido',
        'Informe um valor valido para a corrida.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final passenger = _passengerController.text.trim();
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();
    if (origin.isEmpty || destination.isEmpty) {
      Get.snackbar(
        'Endereco invalido',
        'Informe origem e destino da corrida.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.back(
      result: RideEntity(
        id: widget.ride.id,
        status: widget.ride.status,
        appName: widget.ride.appName,
        paymentMethod: widget.ride.paymentMethod,
        createdAt: widget.ride.createdAt,
        grossValueCents: grossValueCents,
        date: widget.ride.date,
        time: widget.ride.time,
        origin: origin,
        destination: destination,
        rideType: widget.ride.rideType,
        passenger: passenger.isEmpty ? 'Nao informado' : passenger,
        passengerRating: widget.ride.passengerRating,
        totalKm: _totalKm,
        totalTimeSeconds: _durationMinutes * 60,
        durationMinutes: _durationMinutes,
        gainPerKmCents: _totalKm > 0
            ? (grossValueCents / _totalKm).round()
            : 0,
        gainPerHourCents: _durationMinutes > 0
            ? (grossValueCents * 60 / _durationMinutes).round()
            : 0,
      ),
    );
  }

  int _parseCurrencyToCents(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
        ),
      ),
    );
  }
}

class _RouteEstimateCard extends StatelessWidget {
  const _RouteEstimateCard({
    required this.totalKm,
    required this.durationMinutes,
    required this.routeProviderLabel,
    required this.isEstimatingRoute,
    required this.onEstimateRoute,
  });

  final double totalKm;
  final int durationMinutes;
  final String routeProviderLabel;
  final bool isEstimatingRoute;
  final VoidCallback onEstimateRoute;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Calculo da rota',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: isEstimatingRoute ? null : onEstimateRoute,
                icon: isEstimatingRoute
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.route_rounded),
                label: Text(
                  isEstimatingRoute ? 'Calculando...' : 'Recalcular rota',
                ),
              ),
            ],
          ),
          if (routeProviderLabel.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                routeProviderLabel,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _MetricPill(
                  icon: Icons.straighten_rounded,
                  label: 'Km total',
                  value: '${totalKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricPill(
                  icon: Icons.schedule_rounded,
                  label: 'Tempo total',
                  value: '$durationMinutes min',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: colorScheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Estado vazio ──────────────────────────────────────────────────────────

class _RideNotFound extends StatelessWidget {
  const _RideNotFound({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.no_transfer_rounded,
            size: 64,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Corrida nao encontrada.',
            style: context.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Corpo principal ───────────────────────────────────────────────────────

class _RideDetailsBody extends StatefulWidget {
  const _RideDetailsBody({required this.ride, required this.isDark});

  final RideEntity ride;
  final bool isDark;

  @override
  State<_RideDetailsBody> createState() => _RideDetailsBodyState();
}

class _RideDetailsBodyState extends State<_RideDetailsBody>
    with SingleTickerProviderStateMixin {
  final _mapLauncher = const MapAddressLauncherService();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final isDark = widget.isDark;
    final status = RideStatusData.from(ride.status);

    final hPad = Responsive.hp(context, 4.0).clamp(14.0, 20.0);

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RideValueHeroCard(ride: ride, isDark: isDark),
                  const SizedBox(height: 16),

                  RideSectionLabel(
                    label: 'Rota',
                    icon: Icons.map_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),
                  RideRouteCard(
                    ride: ride,
                    isDark: isDark,
                    onOpenOrigin: _canOpenAddress(ride.origin)
                        ? () => _openAddress(ride.origin, 'origem')
                        : null,
                    onOpenDestination: _canOpenAddress(ride.destination)
                        ? () => _openAddress(ride.destination, 'destino')
                        : null,
                  ),
                  const SizedBox(height: 16),

                  RideSectionLabel(
                    label: 'Métricas',
                    icon: Icons.bar_chart_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),
                  RideMetricsGrid(ride: ride, isDark: isDark),
                  const SizedBox(height: 16),

                  RideSectionLabel(
                    label: 'Informações',
                    icon: Icons.info_outline_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),
                  RideInfoCard(ride: ride, status: status, isDark: isDark),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _canOpenAddress(String address) {
    final normalized = address.trim().toLowerCase();
    return normalized.isNotEmpty &&
        normalized != 'origem nao informada' &&
        normalized != 'destino nao informado' &&
        normalized != 'origem não informada' &&
        normalized != 'destino não informado';
  }

  Future<void> _openAddress(String address, String label) async {
    final opened = await _mapLauncher.openAddress(address);
    if (!mounted || opened) {
      return;
    }

    Get.snackbar(
      'Nao foi possivel abrir',
      'Confira o endereco de $label da corrida.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}

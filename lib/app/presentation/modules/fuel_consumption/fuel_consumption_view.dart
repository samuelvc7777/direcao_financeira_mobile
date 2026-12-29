import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_icons.dart';
import '../../../domain/entities/fuel_measurement.dart';
import '../../../domain/repositories/fuel_measurement_repository.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import 'fuel_measurement_history_view.dart';

class FuelConsumptionView extends StatefulWidget {
  const FuelConsumptionView({super.key, this.repository});

  final FuelMeasurementRepository? repository;

  @override
  State<FuelConsumptionView> createState() => _FuelConsumptionViewState();
}

class _FuelConsumptionViewState extends State<FuelConsumptionView> {
  final _form = GlobalKey<FormState>();
  final _distance = TextEditingController();
  final _liters = TextEditingController();

  @override
  void dispose() {
    _distance.dispose();
    _liters.dispose();
    super.dispose();
  }

  void _calculate() {
    if (!_form.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final consumption =
        _parseDecimal(_distance.text)! / _parseDecimal(_liters.text)!;
    if (!consumption.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Revise a distância e os litros informados.'),
        ),
      );
      return;
    }

    final result = _FuelConsumptionResult(
      distance: _distance.text.trim().replaceAll(',', '.'),
      liters: _liters.text.trim().replaceAll(',', '.'),
      consumption: consumption,
      repository: widget.repository,
      accountId: widget.repository?.accountId,
    );
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => result));
  }

  @override
  Widget build(BuildContext context) {
    const decimalKeyboard = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: const CustomAppBar(title: 'Consumo de combustível'),
      body: PageContent(
        child: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Informe a distância e o combustível consumido no mesmo intervalo.',
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _distance,
                  label: 'Distância (km)',
                  hint: '0,0',
                  icon: AppIcons.route,
                  keyboardType: decimalKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: _validatePositive,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _liters,
                  label: 'Combustível consumido (L)',
                  hint: '0,0',
                  icon: AppIcons.fuel,
                  keyboardType: decimalKeyboard,
                  textInputAction: TextInputAction.done,
                  validator: _validatePositive,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _calculate,
                  child: const Text('Calcular'),
                ),
                if (widget.repository case final repository?)
                  TextButton(
                    onPressed: () => _openHistory(context, repository),
                    child: const Text('Histórico de medições'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _decimalPattern = RegExp(r'^\d*[,.]?\d+$');

double? _parseDecimal(String input) {
  final value = input.trim();
  if (!_decimalPattern.hasMatch(value)) return null;
  return double.tryParse(value.replaceAll(',', '.'));
}

String? _validatePositive(String? input) {
  final value = _parseDecimal(input ?? '');
  if (value == null || !value.isFinite || value <= 0) {
    return 'Informe um valor maior que zero.';
  }
  return null;
}

class _FuelConsumptionResult extends StatefulWidget {
  const _FuelConsumptionResult({
    required this.distance,
    required this.liters,
    required this.consumption,
    required this.repository,
    required this.accountId,
  });

  final String distance;
  final String liters;
  final double consumption;
  final FuelMeasurementRepository? repository;
  final String? accountId;

  @override
  State<_FuelConsumptionResult> createState() => _FuelConsumptionResultState();
}

class _FuelConsumptionResultState extends State<_FuelConsumptionResult> {
  late final _measurementId = const Uuid().v4();
  bool _saving = false;
  bool _saved = false;

  Future<void> _save() async {
    final repository = widget.repository;
    final accountId = widget.accountId;
    if (_saving || _saved || repository == null || accountId == null) return;

    setState(() => _saving = true);
    try {
      await repository.save(
        accountId: accountId,
        measurementId: _measurementId,
        method: FuelMeasurementMethod.manual,
        distanceKm: widget.distance,
        liters: widget.liters,
      );
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar a medição. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatted = NumberFormat('0.0', 'pt_BR').format(widget.consumption);
    return Scaffold(
      appBar: const CustomAppBar(title: 'Consumo médio de combustível'),
      body: PageContent(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '$formatted km/L',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Distância'),
                trailing: Text('${widget.distance.replaceAll('.', ',')} km'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Combustível consumido'),
                trailing: Text('${widget.liters.replaceAll('.', ',')} L'),
              ),
              const SizedBox(height: 16),
              if (widget.repository case final repository?) ...[
                if (_saved) ...[
                  const Text('Medição salva.'),
                  FilledButton(
                    onPressed: () => _openHistory(context, repository),
                    child: const Text('Ver histórico'),
                  ),
                ] else if (widget.accountId != null)
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Salvando…' : 'Salvar medição'),
                  ),
              ],
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Ajustar valores'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openHistory(BuildContext context, FuelMeasurementRepository repository) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FuelMeasurementHistoryView(repository: repository),
    ),
  );
}

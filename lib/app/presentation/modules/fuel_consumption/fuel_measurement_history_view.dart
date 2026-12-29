import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/fuel_measurement.dart';
import '../../../domain/repositories/fuel_measurement_repository.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/custom_app_bar.dart';

class FuelMeasurementHistoryView extends StatefulWidget {
  const FuelMeasurementHistoryView({super.key, required this.repository});

  final FuelMeasurementRepository repository;

  @override
  State<FuelMeasurementHistoryView> createState() =>
      _FuelMeasurementHistoryViewState();
}

class _FuelMeasurementHistoryViewState
    extends State<FuelMeasurementHistoryView> {
  late final _accountChanges = widget.repository.accountChanges;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Histórico de medições'),
      body: PageContent(
        child: SafeArea(
          child: StreamBuilder<String?>(
            stream: _accountChanges,
            builder: (context, _) {
              final accountId = widget.repository.accountId;
              if (accountId == null) {
                return const Center(
                  child: Text('Entre na conta para ver o histórico.'),
                );
              }
              return _AccountHistory(
                key: ValueKey(accountId),
                accountId: accountId,
                repository: widget.repository,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AccountHistory extends StatefulWidget {
  const _AccountHistory({
    super.key,
    required this.accountId,
    required this.repository,
  });

  final String accountId;
  final FuelMeasurementRepository repository;

  @override
  State<_AccountHistory> createState() => _AccountHistoryState();
}

class _AccountHistoryState extends State<_AccountHistory> {
  late Future<List<FuelMeasurement>> _history = _load();

  Future<List<FuelMeasurement>> _load() =>
      widget.repository.history(widget.accountId);

  Future<void> _refresh() async {
    final current = _load();
    setState(() => _history = current);
    try {
      await current;
    } catch (_) {
      // The FutureBuilder displays the error and retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FuelMeasurement>>(
      future: _history,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível carregar o histórico.'),
                TextButton(
                  onPressed: _refresh,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final measurements = snapshot.data ?? const [];
        final number = NumberFormat('0.0', 'pt_BR');
        final date = DateFormat('dd/MM/yyyy HH:mm');
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              if (measurements.isEmpty) const Text('Nenhuma medição salva.'),
              for (final measurement in measurements)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${number.format(measurement.kmPerLiter)} km/L'),
                  subtitle: Text(
                    '${date.format(measurement.createdAt.toLocal())} · '
                    '${measurement.method == FuelMeasurementMethod.manual ? 'Manual' : 'GPS'}\n'
                    '${measurement.distanceKm.replaceAll('.', ',')} km · '
                    '${measurement.liters.replaceAll('.', ',')} L',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

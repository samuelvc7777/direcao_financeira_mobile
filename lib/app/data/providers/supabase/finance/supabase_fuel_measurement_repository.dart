import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../domain/entities/fuel_measurement.dart';
import '../../../../domain/repositories/fuel_measurement_repository.dart';

class SupabaseFuelMeasurementRepository implements FuelMeasurementRepository {
  SupabaseFuelMeasurementRepository(this._client);

  static const _table = 'fuel_measurements';
  final SupabaseClient _client;

  @override
  String? get accountId => _client.auth.currentUser?.id;

  @override
  Stream<String?> get accountChanges =>
      _client.auth.onAuthStateChange.map((_) => accountId).distinct();

  @override
  Future<void> save({
    required String accountId,
    required String measurementId,
    required FuelMeasurementMethod method,
    required String distanceKm,
    required String liters,
  }) async {
    _requireAccount(accountId);
    await _client
        .from(_table)
        .upsert(
          {
            'id': measurementId,
            'account_id': accountId,
            'method': method.name,
            'distance_km': distanceKm,
            'liters': liters,
          },
          onConflict: 'account_id,id',
          ignoreDuplicates: true,
        );
  }

  @override
  Future<List<FuelMeasurement>> history(String accountId) async {
    _requireAccount(accountId);
    final rows = await _client
        .from(_table)
        .select(
          'id,created_at,method,distance_km::text,liters::text,km_per_liter',
        )
        .eq('account_id', accountId)
        .order('created_at', ascending: false)
        .order('id', ascending: false);
    _requireAccount(accountId);
    return [
      for (final row in rows)
        FuelMeasurement(
          id: row['id'] as String,
          createdAt: DateTime.parse(row['created_at'] as String),
          method: FuelMeasurementMethod.values.byName(row['method'] as String),
          distanceKm: row['distance_km'] as String,
          liters: row['liters'] as String,
          kmPerLiter: (row['km_per_liter'] as num).toDouble(),
        ),
    ];
  }

  void _requireAccount(String requestedAccountId) {
    if (accountId != requestedAccountId) {
      throw StateError('A conta ativa mudou.');
    }
  }
}

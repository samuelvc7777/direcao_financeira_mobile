import '../entities/fuel_measurement.dart';

abstract interface class FuelMeasurementRepository {
  String? get accountId;
  Stream<String?> get accountChanges;

  Future<void> save({
    required String accountId,
    required String measurementId,
    required FuelMeasurementMethod method,
    required String distanceKm,
    required String liters,
  });

  Future<List<FuelMeasurement>> history(String accountId);
}

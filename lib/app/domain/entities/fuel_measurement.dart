enum FuelMeasurementMethod { manual, gps }

class FuelMeasurement {
  const FuelMeasurement({
    required this.id,
    required this.createdAt,
    required this.method,
    required this.distanceKm,
    required this.liters,
    required this.kmPerLiter,
  });

  final String id;
  final DateTime createdAt;
  final FuelMeasurementMethod method;
  final String distanceKm;
  final String liters;
  final double kmPerLiter;
}

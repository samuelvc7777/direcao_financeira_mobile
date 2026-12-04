typedef RideScreenshotMetrics = ({
  double? rideKm,
  int? rideMinutes,
  double? pickupKm,
  int? pickupMinutes,
});

final _routeStage = RegExp(
  r'\b(\d+)\s*min(?:utos?)?\s*\(\s*(\d+(?:[,.]\d+)?)\s*(km|m)\s*\)',
  caseSensitive: false,
);
final _distance = RegExp(
  r'\b(\d+(?:[,.]\d+)?)\s*km\b(?!\s*/)',
  caseSensitive: false,
);
final _duration = RegExp(r'\b(\d+)\s*min(?:utos?)?\b', caseSensitive: false);

RideScreenshotMetrics parseRideScreenshotMetrics(String text) {
  final stages = _routeStage.allMatches(text).toList();
  if (stages.length == 2) {
    final [pickup, trip] = stages;
    return (
      rideKm: _stageDistance(trip),
      rideMinutes: int.parse(trip[1]!),
      pickupKm: _stageDistance(pickup),
      pickupMinutes: int.parse(pickup[1]!),
    );
  }

  final distances = _distance
      .allMatches(text)
      .map((m) => _decimal(m[1]!))
      .toSet();
  final minutes = _duration
      .allMatches(text)
      .map((m) => int.parse(m[1]!))
      .toSet();
  if (stages.length == 1 && stages.single[3]!.toLowerCase() == 'm') {
    distances.add(_stageDistance(stages.single));
  }

  return (
    rideKm: distances.length == 1 ? distances.single : null,
    rideMinutes: minutes.length == 1 ? minutes.single : null,
    pickupKm: null,
    pickupMinutes: null,
  );
}

double _stageDistance(RegExpMatch match) {
  final value = _decimal(match[2]!);
  return match[3]!.toLowerCase() == 'm' ? value / 1000 : value;
}

double _decimal(String value) => double.parse(value.replaceAll(',', '.'));

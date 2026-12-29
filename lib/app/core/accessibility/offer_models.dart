enum OfferSource {
  live('live'),
  googlePhotos('photos'),
  simulation('simulation');

  const OfferSource(this.code);
  final String code;

  bool get isSimulation => this != OfferSource.live;

  static OfferSource fromRaw({String? sourceCode, bool fromPhotos = false}) {
    if (sourceCode != null) {
      for (final value in OfferSource.values) {
        if (value.code == sourceCode) return value;
      }
    }
    return fromPhotos ? OfferSource.googlePhotos : OfferSource.live;
  }
}

class TrackedOffer {
  const TrackedOffer({
    required this.localOfferId,
    required this.rideId,
    required this.platform,
    required this.source,
    required this.detectedAt,
    required this.grossValueCents,
    required this.totalKm,
    required this.totalMinutes,
    this.pickupKm,
    this.pickupMinutes,
    this.tripKm,
    this.tripMinutes,
    this.origin,
    this.destination,
    this.passengerRating,
    this.rideType,
    this.externalOfferId,
    this.indicators = const {},
    this.status = 'PENDENTE',
  });

  final String localOfferId;
  final int rideId;
  final String platform;
  final OfferSource source;
  final DateTime detectedAt;
  final int grossValueCents;
  final double? pickupKm;
  final int? pickupMinutes;
  final double? tripKm;
  final int? tripMinutes;
  final double totalKm;
  final int totalMinutes;
  final String? origin;
  final String? destination;
  final double? passengerRating;
  final String? rideType;
  final String? externalOfferId;
  final Map<String, Object?> indicators;
  final String status;

  double get gainPerKm => totalKm > 0 ? (grossValueCents / 100.0) / totalKm : 0.0;
  double get gainPerHour =>
      totalMinutes > 0 ? ((grossValueCents / 100.0) / totalMinutes) * 60.0 : 0.0;
  bool get hasReliableMetrics =>
      grossValueCents > 0 && totalKm > 0 && totalMinutes > 0;
}

String canonicalOfferPlatform(String? raw) {
  final text = (raw ?? '').trim();
  final lower = text.toLowerCase();
  if (lower == 'movesj' || lower == 'move' || lower.contains('movesj')) {
    return 'MoveSj';
  }
  if (lower == 'melevasj' || lower.contains('me leva sj')) {
    return 'MeLevaSJ';
  }
  if (lower.contains('uber')) {
    return 'Uber';
  }
  if (lower.contains('99')) {
    return '99';
  }
  return text.isEmpty ? 'App' : text;
}

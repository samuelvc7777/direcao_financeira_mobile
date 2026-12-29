import '../../domain/entities/detected_ride_draft_entity.dart';
import 'offer_models.dart';

class _OfferFingerprint {
  _OfferFingerprint({
    required this.source,
    required this.platform,
    required this.recordedAt,
    required this.valueCents,
    required this.totalKm,
    required this.totalMinutes,
    required this.origin,
    required this.destination,
    required this.originStreet,
    required this.destinationStreet,
    required this.passenger,
    required this.externalOfferId,
  });

  final OfferSource source;
  final String platform;
  DateTime recordedAt;
  final int valueCents;
  final double totalKm;
  final int totalMinutes;
  final String origin;
  final String destination;
  final String originStreet;
  final String destinationStreet;
  final String passenger;
  final String externalOfferId;
}

/// Independent per-(source, platform) deduplicator tolerant to minor OCR noise.
/// Never collapses offers across distinct platforms or between live and simulation.
class OfferDeduplicator {
  OfferDeduplicator({
    this.window = const Duration(seconds: 20),
    this.maxPerPartition = 16,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration window;
  final int maxPerPartition;
  final DateTime Function() _now;
  final Map<String, List<_OfferFingerprint>> _partitions = {};

  bool isDuplicate(
    DetectedRideDraftEntity ride, {
    required OfferSource source,
    String? externalOfferId,
  }) {
    final current = _build(ride, source: source, externalOfferId: externalOfferId);
    final key = '${source.code}:${current.platform}';
    final list = _partitions[key];
    if (list == null || list.isEmpty) return false;
    final now = _now();
    list.removeWhere((item) => now.difference(item.recordedAt) > window);
    for (final prev in list.reversed) {
      if (_matches(prev, current)) {
        if (current.platform == 'Uber' || current.platform == '99') {
          prev.recordedAt = now;
        }
        return true;
      }
    }
    return false;
  }

  void remember(
    DetectedRideDraftEntity ride, {
    required OfferSource source,
    String? externalOfferId,
  }) {
    final fp = _build(ride, source: source, externalOfferId: externalOfferId);
    final key = '${source.code}:${fp.platform}';
    final list = _partitions.putIfAbsent(key, () => []);
    final now = _now();
    list.removeWhere((item) => now.difference(item.recordedAt) > window);
    list.add(fp);
    while (list.length > maxPerPartition) {
      list.removeAt(0);
    }
  }

  void clearSource(OfferSource source) {
    _partitions.removeWhere((key, _) => key.startsWith('${source.code}:'));
  }

  void clear() => _partitions.clear();

  _OfferFingerprint _build(
    DetectedRideDraftEntity ride, {
    required OfferSource source,
    String? externalOfferId,
  }) {
    final platform = canonicalOfferPlatform(ride.platformName);
    final originRaw = ride.originAddress ?? '';
    final destRaw = ride.destinationAddress ?? '';
    final origin = _normalizeAddress(originRaw, platform);
    final dest = _normalizeAddress(destRaw, platform);
    return _OfferFingerprint(
      source: source,
      platform: platform,
      recordedAt: _now(),
      valueCents: ride.grossValueCents,
      totalKm: ride.totalKm,
      totalMinutes: (ride.totalTimeSeconds / 60).round(),
      origin: origin,
      destination: dest,
      originStreet: _streetPrefix(originRaw, platform),
      destinationStreet: _streetPrefix(destRaw, platform),
      passenger: _normalizePlain(ride.passengerName ?? ''),
      externalOfferId: (externalOfferId ?? '').trim(),
    );
  }

  bool _matches(_OfferFingerprint prev, _OfferFingerprint curr) {
    if (prev.source != curr.source || prev.platform != curr.platform) {
      return false;
    }
    if (prev.externalOfferId.isNotEmpty && curr.externalOfferId.isNotEmpty) {
      return prev.externalOfferId == curr.externalOfferId;
    }
    if (curr.valueCents <= 0 || (prev.valueCents - curr.valueCents).abs() > (curr.platform == 'MoveSj' ? 10 : 0)) {
      return false;
    }
    final kmTolerance = curr.platform == 'MoveSj' ? 0.25 : 0.05;
    final minTolerance = curr.platform == 'MoveSj' ? 2 : 1;
    if ((prev.totalKm - curr.totalKm).abs() > kmTolerance ||
        (prev.totalMinutes - curr.totalMinutes).abs() > minTolerance) {
      return false;
    }
    if (prev.origin.isEmpty && curr.origin.isEmpty &&
        prev.destination.isEmpty && curr.destination.isEmpty) {
      return prev.totalKm == curr.totalKm &&
          prev.totalMinutes == curr.totalMinutes &&
          prev.passenger == curr.passenger;
    }
    final sameOrigin = _sameEndpoint(
      prev.origin,
      curr.origin,
      prev.originStreet,
      curr.originStreet,
    );
    final sameDest = _sameEndpoint(
      prev.destination,
      curr.destination,
      prev.destinationStreet,
      curr.destinationStreet,
    );
    return sameOrigin && sameDest;
  }

  bool _sameEndpoint(String a, String b, String streetA, String streetB) {
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    if (_isTruncated(a, b)) return true;
    return _sameStreetMinorNoise(streetA, streetB, a, b);
  }

  bool _isTruncated(String a, String b) {
    final shorter = a.length < b.length ? a : b;
    final longer = a.length < b.length ? b : a;
    return shorter.length >= 8 &&
        RegExp(r'[a-z]').hasMatch(shorter) &&
        RegExp(r'[0-9]').hasMatch(shorter) &&
        longer.startsWith('$shorter ');
  }

  bool _sameStreetMinorNoise(
    String streetA,
    String streetB,
    String a,
    String b,
  ) {
    if (streetA.length < 8 || streetA != streetB) return false;
    final x = a.substring(streetA.length).trim();
    final y = b.substring(streetB.length).trim();
    if (x.length < 6 || y.length < 6 || (x.length - y.length).abs() > 1) {
      return false;
    }
    var i = 0;
    while (i < x.length && i < y.length && x[i] == y[i]) {
      i++;
    }
    final skipX = x.length >= y.length ? 1 : 0;
    final skipY = y.length >= x.length ? 1 : 0;
    if (skipX == 1 && (i >= x.length || !RegExp(r'[a-z]').hasMatch(x[i]))) {
      return false;
    }
    if (skipY == 1 && (i >= y.length || !RegExp(r'[a-z]').hasMatch(y[i]))) {
      return false;
    }
    return x.substring(i + skipX) == y.substring(i + skipY);
  }

  String _streetPrefix(String raw, String platform) {
    if (!raw.contains(',')) return '';
    return _normalizeAddress(raw.split(',').first, platform);
  }

  String _normalizeAddress(String raw, String platform) {
    var text = _normalizePlain(raw)
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    if (platform == 'Uber') {
      text = text.replaceFirst(RegExp(r'^voce esta offline '), '');
    }
    return text;
  }

  String _normalizePlain(String raw) {
    var text = raw.toLowerCase();
    const accents = 'áàâãéêíóôõúüç';
    const plain = 'aaaaeeiooouuc';
    for (var i = 0; i < accents.length; i++) {
      text = text.replaceAll(accents[i], plain[i]);
    }
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

import 'dart:async';

import '../../domain/entities/detected_ride_draft_entity.dart';
import 'offer_models.dart';

typedef OfferLeg = ({double km, int minutes});

class RecentOffer {
  const RecentOffer({
    required this.id,
    required this.platform,
    required this.detectedAt,
    required this.valueCents,
    required this.origin,
    required this.destination,
    required this.pickup,
    required this.trip,
    this.fromPhotos = false,
    this.localOfferId,
    this.totalKm = 0.0,
    this.totalMinutes = 0,
    this.passengerRating,
    this.rideType,
    this.externalOfferId,
  });

  final int id;
  final String platform;
  final DateTime detectedAt;
  final int valueCents;
  final String? origin;
  final String? destination;
  final OfferLeg? pickup;
  final OfferLeg? trip;
  final bool fromPhotos;
  final String? localOfferId;
  final double totalKm;
  final int totalMinutes;
  final double? passengerRating;
  final String? rideType;
  final String? externalOfferId;
}

class RecentOfferCache {
  static const lifetime = Duration(seconds: 90);
  static const limit = 8;
  static const supportedPlatforms = ['Uber', '99', 'MoveSj', 'MeLevaSJ'];

  // Separate partitions so Google Fotos simulations never mix with or evict live offers.
  final Map<String, List<RecentOffer>> _liveByPlatform = {
    for (final p in supportedPlatforms) p: <RecentOffer>[],
  };
  final Map<String, List<RecentOffer>> _photoByPlatform = {
    for (final p in supportedPlatforms) p: <RecentOffer>[],
  };

  final DateTime Function() _now;
  Timer? _timer;
  int _errors = 0;

  RecentOfferCache({DateTime Function()? now}) : _now = now ?? DateTime.now;

  void remember(
    int id,
    DetectedRideDraftEntity ride,
    Object? legs, {
    bool legsError = false,
    bool fromPhotos = false,
    String? localOfferId,
    String? externalOfferId,
  }) {
    // A cache failure must never cause a successfully saved ride to be queued again.
    try {
      final platform = canonicalOfferPlatform(ride.platformName);
      final targetMap = fromPhotos ? _photoByPlatform : _liveByPlatform;
      final offers = targetMap[platform];
      final detectedAt = ride.detectedAt;
      if (offers == null || detectedAt == null || id >= 0) return;
      final age = _now().difference(detectedAt);
      if (age.isNegative || age >= lifetime) return;
      if (legsError) _errors++;

      OfferLeg? leg(String key) {
        if (legs is! Map) return null;
        final km = legs['${key}_km'];
        final minutes = legs['${key}_minutes'];
        if (km is! num ||
            !km.isFinite ||
            km < 0 ||
            minutes is! int ||
            minutes < 0) {
          return null;
        }
        return (km: km.toDouble(), minutes: minutes);
      }

      final pickup = leg('pickup');
      final trip = leg('trip');
      final complete = pickup != null && trip != null;
      if (legs != null && !complete) _errors++;
      offers.removeWhere((offer) => offer.id == id);
      offers.add(
        RecentOffer(
          id: id,
          platform: platform,
          detectedAt: detectedAt,
          valueCents: ride.grossValueCents,
          origin: ride.originAddress,
          destination: ride.destinationAddress,
          pickup: complete ? pickup : null,
          trip: complete ? trip : null,
          fromPhotos: fromPhotos,
          localOfferId: localOfferId,
          totalKm: ride.totalKm,
          totalMinutes: (ride.totalTimeSeconds / 60).round(),
          passengerRating: ride.passengerRating,
          rideType: ride.rideType,
          externalOfferId: externalOfferId,
        ),
      );
      offers.sort((a, b) => a.detectedAt.compareTo(b.detectedAt));
      if (offers.length > limit) offers.removeAt(0);
      _expire();
    } catch (_) {
      _errors++;
    }
  }

  void removeById(int rideId) {
    for (final map in [_liveByPlatform, _photoByPlatform]) {
      for (final list in map.values) {
        list.removeWhere((o) => o.id == rideId);
      }
    }
  }

  // A single one-shot timer, idle when all lists are empty.
  void _expire() {
    _timer?.cancel();
    _timer = null;
    final now = _now();
    DateTime? next;
    for (final map in [_liveByPlatform, _photoByPlatform]) {
      for (final offers in map.values) {
        offers.removeWhere((o) => now.difference(o.detectedAt) >= lifetime);
        if (offers.isEmpty) continue;
        final expiry = offers.first.detectedAt.add(lifetime);
        if (next == null || expiry.isBefore(next)) next = expiry;
      }
    }
    if (next != null) _timer = Timer(next.difference(now), _expire);
  }

  List<RecentOffer> recentBySource(
    String platform, {
    required bool fromPhotos,
  }) {
    final now = _now();
    final canonical = canonicalOfferPlatform(platform);
    final sourceMap = fromPhotos ? _photoByPlatform : _liveByPlatform;
    return List.unmodifiable(
      (sourceMap[canonical] ?? const <RecentOffer>[]).where((o) {
        final age = now.difference(o.detectedAt);
        return !age.isNegative && age < lifetime;
      }),
    );
  }

  List<RecentOffer> recent(String platform) {
    final live = recentBySource(platform, fromPhotos: false);
    final photos = recentBySource(platform, fromPhotos: true);
    if (photos.isEmpty) return live;
    if (live.isEmpty) return photos;
    final combined = [...live, ...photos]
      ..sort((a, b) => a.detectedAt.compareTo(b.detectedAt));
    return List.unmodifiable(combined);
  }

  int get totalLiveCount =>
      supportedPlatforms.fold(0, (acc, p) => acc + recentBySource(p, fromPhotos: false).length);

  String get summary {
    final lines = ['Cache de ofertas (90 s)'];
    for (final platform in supportedPlatforms) {
      final live = recentBySource(platform, fromPhotos: false);
      final photos = recentBySource(platform, fromPhotos: true);
      final total = live.length + photos.length;
      if (total == 0 && (platform == 'MoveSj' || platform == 'MeLevaSJ')) {
        continue;
      }
      final complete = [...live, ...photos].where((o) => o.pickup != null).length;
      lines.add('$platform: $total · Com os dois trechos: $complete');
    }
    lines.add('Falhas do cache: $_errors');
    return lines.join('\n');
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    for (final map in [_liveByPlatform, _photoByPlatform]) {
      for (final offers in map.values) {
        offers.clear();
      }
    }
    _errors = 0;
  }
}

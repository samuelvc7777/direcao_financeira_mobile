import 'dart:async';

import '../../domain/entities/detected_ride_draft_entity.dart';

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
}

class RecentOfferCache {
  static const lifetime = Duration(seconds: 90);
  static const limit = 8;
  final _byPlatform = {'Uber': <RecentOffer>[], '99': <RecentOffer>[]};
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
  }) {
    // A cache failure must never cause a successfully saved ride to be queued again.
    try {
      final platform = ride.platformName;
      final offers = _byPlatform[platform];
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
          platform: platform!,
          detectedAt: detectedAt,
          valueCents: ride.grossValueCents,
          origin: ride.originAddress,
          destination: ride.destinationAddress,
          pickup: complete ? pickup : null,
          trip: complete ? trip : null,
          fromPhotos: fromPhotos,
        ),
      );
      offers.sort((a, b) => a.detectedAt.compareTo(b.detectedAt));
      if (offers.length > limit) offers.removeAt(0);
      _expire();
    } catch (_) {
      _errors++;
    }
  }

  // A single one-shot timer, idle when both lists are empty.
  void _expire() {
    _timer?.cancel();
    _timer = null;
    final now = _now();
    DateTime? next;
    for (final offers in _byPlatform.values) {
      offers.removeWhere((o) => now.difference(o.detectedAt) >= lifetime);
      if (offers.isEmpty) continue;
      final expiry = offers.first.detectedAt.add(lifetime);
      if (next == null || expiry.isBefore(next)) next = expiry;
    }
    if (next != null) _timer = Timer(next.difference(now), _expire);
  }

  List<RecentOffer> recent(String platform) {
    final now = _now();
    return List.unmodifiable(
      (_byPlatform[platform] ?? <RecentOffer>[]).where((o) {
        final age = now.difference(o.detectedAt);
        return !age.isNegative && age < lifetime;
      }),
    );
  }

  String get summary {
    final lines = ['Cache de ofertas (90 s)'];
    for (final platform in _byPlatform.keys) {
      final offers = recent(platform);
      final complete = offers.where((o) => o.pickup != null).length;
      lines.add('$platform: ${offers.length} · Com os dois trechos: $complete');
    }
    lines.add('Falhas do cache: $_errors');
    return lines.join('\n');
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    for (final offers in _byPlatform.values) {
      offers.clear();
    }
    _errors = 0;
  }
}

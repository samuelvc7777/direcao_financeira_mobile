import 'offer_models.dart';

class ComparedOfferEntry {
  const ComparedOfferEntry({
    required this.offer,
    required this.expiresAt,
    required this.score,
    required this.comparable,
  });

  final TrackedOffer offer;
  final DateTime expiresAt;
  final double? score;
  final bool comparable;
}

class OfferComparisonSnapshot {
  const OfferComparisonSnapshot({
    required this.visible,
    required this.extraCount,
    required this.totalActive,
    required this.bestOfferId,
  });

  final List<ComparedOfferEntry> visible;
  final int extraCount;
  final int totalActive;
  final String? bestOfferId;

  bool get isMulti => totalActive >= 2;
}

class OfferComparisonController {
  OfferComparisonController({
    DateTime Function()? now,
    this.displayDuration = const Duration(seconds: 10),
    this.maxVisible = 3,
    this.maxStored = 12,
    this.gainPerKmGood = 2.60,
    this.gainPerHourGood = 32.50,
    this.useGainPerKm = true,
    this.useGainPerHour = true,
    this.useProfitPerHour = true,
    this.useRating = true,
    this.fuelCostPerKm = 0.0,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration displayDuration;
  final int maxVisible;
  final int maxStored;
  final double gainPerKmGood;
  final double gainPerHourGood;
  final bool useGainPerKm;
  final bool useGainPerHour;
  final bool useProfitPerHour;
  final bool useRating;
  final double fuelCostPerKm;

  final Map<String, ComparedOfferEntry> _entries = {};

  void addOffer(TrackedOffer offer) {
    final now = _now();
    _prune(now);
    final existing = _entries[offer.localOfferId];
    // Never reset the expiration timer of an already visible offer.
    final expiresAt = existing?.expiresAt ?? now.add(displayDuration);
    final comparable = offer.hasReliableMetrics;
    final score = comparable ? _score(offer) : null;
    _entries[offer.localOfferId] = ComparedOfferEntry(
      offer: offer,
      expiresAt: expiresAt,
      score: score,
      comparable: comparable,
    );
    while (_entries.length > maxStored) {
      final oldest = _entries.values.reduce(
        (a, b) => a.offer.detectedAt.isBefore(b.offer.detectedAt) ? a : b,
      );
      _entries.remove(oldest.offer.localOfferId);
    }
  }

  void removeById(String localOfferId) => _entries.remove(localOfferId);

  void clear() => _entries.clear();

  OfferComparisonSnapshot snapshot() {
    final now = _now();
    _prune(now);
    final all = _entries.values.toList();
    final allComparable = all.length >= 2 && all.every((e) => e.comparable);
    if (allComparable) {
      all.sort((a, b) {
        final scoreDiff = (b.score ?? double.negativeInfinity).compareTo(
          a.score ?? double.negativeInfinity,
        );
        if (scoreDiff != 0) return scoreDiff;
        return b.offer.detectedAt.compareTo(a.offer.detectedAt);
      });
    } else {
      all.sort((a, b) => b.offer.detectedAt.compareTo(a.offer.detectedAt));
    }

    String? bestId;
    if (allComparable) {
      final top = all[0].score;
      final second = all[1].score;
      if (top != null && second != null && (top - second).abs() > 0.0001) {
        bestId = all[0].offer.localOfferId;
      }
    }

    final visible = all.take(maxVisible).toList(growable: false);
    return OfferComparisonSnapshot(
      visible: visible,
      extraCount: (all.length - visible.length).clamp(0, all.length),
      totalActive: all.length,
      bestOfferId: bestId,
    );
  }

  void _prune(DateTime now) {
    _entries.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
  }

  double _score(TrackedOffer offer) {
    var total = 0.0;
    var weight = 0.0;
    if (useGainPerKm && gainPerKmGood > 0) {
      total += (offer.gainPerKm / gainPerKmGood) * 0.40;
      weight += 0.40;
    }
    if (useGainPerHour && gainPerHourGood > 0) {
      total += (offer.gainPerHour / gainPerHourGood) * 0.30;
      weight += 0.30;
    }
    if (useProfitPerHour && gainPerHourGood > 0) {
      final profit = (offer.grossValueCents / 100.0) - (offer.totalKm * fuelCostPerKm);
      final profitPerHour = (profit / offer.totalMinutes) * 60.0;
      total += (profitPerHour / gainPerHourGood) * 0.25;
      weight += 0.25;
    }
    if (useRating && offer.passengerRating != null) {
      total += (offer.passengerRating! / 5.0) * 0.05;
      weight += 0.05;
    }
    if (weight <= 0) {
      return (offer.gainPerKm * 0.5) + ((offer.gainPerHour / 20.0) * 0.5);
    }
    return total / weight;
  }
}

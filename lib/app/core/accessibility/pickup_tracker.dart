import 'offer_models.dart';
import 'recent_offer_cache.dart';

enum PickupMatchStatus { matched, ambiguous, unmatched, ignored }

class PickupMatchResult {
  const PickupMatchResult._({
    required this.status,
    this.offer,
    this.candidates = const [],
    this.reason,
    this.platform,
    this.photo = false,
  });

  factory PickupMatchResult.matched(RecentOffer offer) => PickupMatchResult._(
    status: PickupMatchStatus.matched,
    offer: offer,
    platform: offer.platform,
    photo: offer.fromPhotos,
  );

  factory PickupMatchResult.ambiguous(
    List<RecentOffer> candidates,
    String platform,
    bool photo,
  ) => PickupMatchResult._(
    status: PickupMatchStatus.ambiguous,
    candidates: List.unmodifiable(candidates),
    reason: 'Mais de uma oferta compatível',
    platform: platform,
    photo: photo,
  );

  factory PickupMatchResult.unmatched(
    String reason, {
    String? platform,
    bool photo = false,
  }) => PickupMatchResult._(
    status: PickupMatchStatus.unmatched,
    reason: reason,
    platform: platform,
    photo: photo,
  );

  factory PickupMatchResult.ignored() =>
      const PickupMatchResult._(status: PickupMatchStatus.ignored);

  final PickupMatchStatus status;
  final RecentOffer? offer;
  final List<RecentOffer> candidates;
  final String? reason;
  final String? platform;
  final bool photo;

  bool get isMatched => status == PickupMatchStatus.matched;
  bool get isAmbiguous => status == PickupMatchStatus.ambiguous;
}

/// Session-only recognition. No OCR frame, passenger name or payment is retained.
class PickupTracker {
  PickupTracker(this.cache, {required this.isPending, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const supportedPlatforms = {'Uber', '99', 'MoveSj', 'MeLevaSJ'};
  static const externalNavPlatforms = {'Waze', 'GoogleMaps'};

  final RecentOfferCache cache;
  final Future<bool> Function(RecentOffer) isPending;
  final DateTime Function() _now;
  final Map<String, Set<int>> _conflictsByPartition = {};
  RecentOffer? _active;
  RecentOffer? get active => _active;
  DateTime? startedAt;
  int _detections = 0;
  int _matches = 0;
  int _ambiguous = 0;
  int _errors = 0;
  int _generation = 0;
  String? _lastRejection;
  String? _lastPlatform;
  bool _checking = false;

  Future<void> observe(Object? signal) async {
    if (_active != null || _checking) return;
    await observeWithResult(signal, allowWhenActive: false);
  }

  Future<PickupMatchResult> observeWithResult(
    Object? signal, {
    Set<int> excludeRideIds = const {},
    bool allowWhenActive = true,
  }) async {
    if ((!allowWhenActive && _active != null) || _checking) {
      return PickupMatchResult.ignored();
    }
    final generation = _generation;
    try {
      if (signal is! Map) throw const FormatException();
      final rawPlatform = (signal['platform'] as String?)?.trim() ?? '';
      final isExternalNav =
          signal['external_nav'] == true &&
          externalNavPlatforms.contains(rawPlatform);
      final platform = isExternalNav
          ? rawPlatform
          : canonicalOfferPlatform(rawPlatform);
      if (!isExternalNav && !supportedPlatforms.contains(platform)) {
        return PickupMatchResult.ignored();
      }
      final photo = signal['photo'] == true;
      _detections++;
      _lastPlatform = platform;

      final List<String> candidatePlatforms = isExternalNav
          ? _resolveCandidatePlatforms(signal['candidate_platforms'])
          : [platform];
      final now = _now();
      final rawOffers = <RecentOffer>[];
      final conflicts = <int>{};
      for (final p in candidatePlatforms) {
        final partitionKey = '${photo ? 'photos' : 'live'}:$p';
        final partitionConflicts = _conflictsByPartition.putIfAbsent(
          partitionKey,
          () => <int>{},
        );
        final rawForPlatform = cache.recentBySource(p, fromPhotos: photo);
        if (partitionConflicts.isNotEmpty) {
          partitionConflicts.retainAll(rawForPlatform.map((o) => o.id));
        }
        rawOffers.addAll(rawForPlatform);
        conflicts.addAll(partitionConflicts);
      }
      final maxAge = isExternalNav
          ? const Duration(seconds: 90)
          : const Duration(seconds: 45);
      final offers = rawOffers
          .where((o) => !excludeRideIds.contains(o.id))
          .where((o) {
            if (!isExternalNav) return true;
            final age = now.difference(o.detectedAt);
            return !age.isNegative && age <= maxAge;
          })
          .toList();
      if (offers.isEmpty) {
        _lastRejection = 'Nenhuma oferta recente da mesma fonte';
        return PickupMatchResult.unmatched(
          _lastRejection!,
          platform: platform,
          photo: photo,
        );
      }

      final address = signal['address'] as String?;
      final minutes = signal['minutes'] as int?;
      final km = (signal['km'] as num?)?.toDouble();
      final externalOfferId = signal['external_offer_id'] as String?;
      final List<RecentOffer> matches;

      if (externalOfferId != null && externalOfferId.trim().isNotEmpty) {
        matches = offers
            .where((o) => o.externalOfferId == externalOfferId.trim())
            .toList();
      } else if (!isExternalNav && platform == 'Uber' && address != null) {
        final key = _street(address);
        if (key == null) {
          _lastRejection = 'Endereço de embarque incompleto';
          return PickupMatchResult.unmatched(
            _lastRejection!,
            platform: platform,
            photo: photo,
          );
        }
        matches = offers.where((o) => _street(o.origin) == key).toList();
        // A subsequent ETA must not override a conflicting or ambiguous pickup panel.
        if (matches.length != 1) {
          final partitionKey = '${photo ? 'photos' : 'live'}:$platform';
          _conflictsByPartition
              .putIfAbsent(partitionKey, () => <int>{})
              .addAll(offers.map((o) => o.id));
        }
      } else if (minutes != null &&
          minutes > 0 &&
          km != null &&
          km.isFinite &&
          km > 0) {
        if (offers.any((o) => o.pickup == null || conflicts.contains(o.id))) {
          _lastRejection = 'Embarque incompleto ou endereço conflitante';
          return PickupMatchResult.unmatched(
            _lastRejection!,
            platform: platform,
            photo: photo,
          );
        }
        final strictMatches = offers.where((offer) {
          final leg = offer.pickup!;
          return _matchesStrict(leg, minutes, km);
        }).toList();
        matches = strictMatches.isNotEmpty || !isExternalNav
            ? strictMatches
            : offers
                  .where(
                    (offer) => _matchesExternalNav(offer.pickup!, minutes, km),
                  )
                  .toList();
        if (matches.length == 1) {
          final age = _now().difference(matches.single.detectedAt);
          if (age.isNegative || age > maxAge) {
            _lastRejection = isExternalNav
                ? 'Oferta com mais de 90 s para comparação externa'
                : 'Oferta com mais de 45 s para comparação por medidas';
            return PickupMatchResult.unmatched(
              _lastRejection!,
              platform: platform,
              photo: photo,
            );
          }
        }
      } else {
        _lastRejection =
            'Faltam endereço confirmado ou tempo e distância juntos';
        return PickupMatchResult.unmatched(
          _lastRejection!,
          platform: platform,
          photo: photo,
        );
      }

      if (matches.isEmpty) {
        _lastRejection = address != null
            ? 'Endereço de embarque diferente'
            : 'Medidas de embarque incompatíveis';
        return PickupMatchResult.unmatched(
          _lastRejection!,
          platform: platform,
          photo: photo,
        );
      }
      if (matches.length > 1) {
        _ambiguous++;
        _lastRejection = 'Mais de uma oferta compatível';
        return PickupMatchResult.ambiguous(matches, platform, photo);
      }

      final offer = matches.single;
      _checking = true;
      final pending = await isPending(offer);
      if (generation != _generation) return PickupMatchResult.ignored();
      final current = [
        for (final p in candidatePlatforms)
          ...cache.recentBySource(p, fromPhotos: photo),
      ]
          .where((o) => !excludeRideIds.contains(o.id))
          .where((o) {
            if (!isExternalNav) return true;
            final age = now.difference(o.detectedAt);
            return !age.isNegative && age <= maxAge;
          })
          .toList();
      if (!pending ||
          current.length != offers.length ||
          !current.every(offers.contains)) {
        _lastRejection = 'Oferta alterada, expirada ou já encerrada';
        return PickupMatchResult.unmatched(
          _lastRejection!,
          platform: platform,
          photo: photo,
        );
      }
      if (!allowWhenActive || _active == null) {
        _active = offer;
        startedAt = _now();
      }
      _matches++;
      _lastRejection = null;
      return PickupMatchResult.matched(offer);
    } catch (_) {
      _errors++;
      _lastRejection = 'Falha ao conferir a oferta';
      return PickupMatchResult.unmatched(_lastRejection!);
    } finally {
      if (generation == _generation) _checking = false;
    }
  }

  static bool _matchesStrict(OfferLeg leg, int minutes, double km) =>
      leg.minutes > 0 &&
      leg.km > 0 &&
      minutes >= leg.minutes - 2 &&
      minutes <= leg.minutes + 1 &&
      km >= leg.km - (leg.km * 0.25).clamp(0.025, 0.251) &&
      km <= leg.km + (leg.km * 0.1).clamp(0.01, 0.101);

  static bool _matchesExternalNav(OfferLeg leg, int minutes, double km) {
    if (leg.minutes <= 0 || leg.km <= 0) return false;
    final minDrop = (leg.minutes * 0.35).round().clamp(2, 60);
    final minGain = (leg.minutes * 0.5).ceil().clamp(3, 60);
    final kmDrop = (leg.km * 0.35).clamp(0.35, 1.5);
    final kmGain = (leg.km * 0.5).clamp(0.5, 2.0);
    final minMinutes = (leg.minutes - minDrop).clamp(1, leg.minutes);
    final maxMinutes = leg.minutes + minGain;
    final minKm = (leg.km - kmDrop).clamp(0.05, leg.km);
    final maxKm = leg.km + kmGain;
    return minutes >= minMinutes &&
        minutes <= maxMinutes &&
        km >= minKm &&
        km <= maxKm;
  }

  static List<String> _resolveCandidatePlatforms(Object? raw) {
    if (raw is List) {
      final parsed = raw
          .map((item) => canonicalOfferPlatform(item?.toString()))
          .where(supportedPlatforms.contains)
          .toSet()
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return supportedPlatforms.toList();
  }

  static String? _street(String? address) {
    var text = (address ?? '').toLowerCase();
    const accents = 'áàâãéêíóôõúüç';
    const plain = 'aaaaeeiooouuc';
    for (var i = 0; i < accents.length; i++) {
      text = text.replaceAll(accents[i], plain[i]);
    }
    text = text
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceFirst(RegExp(r'^r '), 'rua ')
        .replaceFirst(RegExp(r'^av '), 'avenida ');
    return RegExp(
      r'^(?:rua|avenida|travessa|alameda|praca) [a-z ]{3,80} [0-9]{1,6}\b',
    ).firstMatch(text)?.group(0);
  }

  int get matchesCount => _matches;
  int get ambiguousCount => _ambiguous;

  String get summary {
    final offer = _active;
    final status = offer == null
        ? 'Nenhuma'
        : '${offer.platform} · R\$ ${(offer.valueCents / 100).toStringAsFixed(2).replaceAll('.', ',')}'
              '${offer.fromPhotos ? ' · Google Fotos' : ''}';
    return 'Navegações detectadas: $_detections${_lastPlatform == null ? '' : ' · $_lastPlatform'}\n'
        'Correspondências confirmadas: $_matches · Ambíguas: $_ambiguous\n'
        'Corrida ativa: $status\n'
        'Última rejeição: ${_lastRejection ?? 'nenhuma'}\n'
        'Falhas de identificação: $_errors';
  }

  void reset() {
    _generation++;
    _checking = false;
    _active = null;
    startedAt = null;
    _lastRejection = null;
    _conflictsByPartition.clear();
    cache.clear();
  }
}

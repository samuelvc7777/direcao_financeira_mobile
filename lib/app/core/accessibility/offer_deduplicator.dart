import '../../domain/entities/detected_ride_draft_entity.dart';
import 'offer_models.dart';

class _ParsedAddress {
  const _ParsedAddress({
    required this.normalized,
    required this.streetPrefix,
    required this.houseNumber,
    required this.meaningfulTokens,
  });

  final String normalized;
  final String streetPrefix;
  final String? houseNumber;
  final Set<String> meaningfulTokens;
}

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
    required this.passenger,
    required this.externalOfferId,
    required this.localOfferId,
  });

  final OfferSource source;
  final String platform;
  DateTime recordedAt;
  final int valueCents;
  final double totalKm;
  final int totalMinutes;
  final _ParsedAddress origin;
  final _ParsedAddress destination;
  final String passenger;
  final String externalOfferId;
  final String localOfferId;
}

/// Independent per-(source, platform) deduplicator tolerant to minor OCR noise,
/// missing-number truncation, and Brazilian street abbreviations while strictly
/// preserving distinct prices, streets, and house numbers.
class OfferDeduplicator {
  OfferDeduplicator({
    this.window = const Duration(seconds: 20),
    this.maxPerPartition = 16,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const _ignoredTokens = <String>{
    'avenida',
    'alameda',
    'bairro',
    'brasil',
    'de',
    'da',
    'das',
    'definir',
    'do',
    'dos',
    'estrada',
    'minas',
    'para',
    'praca',
    'rodovia',
    'rua',
    'santa',
    'sao',
    'sn',
    'travessa',
  };

  static const _ocrConfusions = <String>{
    'o0',
    '0o',
    'i1',
    '1i',
    'l1',
    '1l',
    's5',
    '5s',
    'b8',
    '8b',
    'z2',
    '2z',
  };

  static final _numericToken = RegExp(r'^\d{1,5}$');
  static final _statusPrefixes = RegExp(
    r'^(?:voce esta (?:offline|online)|ficar (?:offline|online))\s+',
  );
  static final _rawStatusRegex = RegExp(
    r'\b(?:voc[eê]\s+est[aá]\s+(?:offline|online)|ficar\s+(?:offline|online))\b',
    caseSensitive: false,
  );
  static final _isolatedLeadingNoise = RegExp(
    r'^[a-z]\s+(?=(?:rua|avenida|praca|alameda|travessa|rodovia|estrada)\b)',
  );

  final Duration window;
  final int maxPerPartition;
  final DateTime Function() _now;
  final Map<String, List<_OfferFingerprint>> _partitions = {};

  bool isDuplicate(
    DetectedRideDraftEntity ride, {
    required OfferSource source,
    String? externalOfferId,
    String? localOfferId,
  }) {
    final current = _build(
      ride,
      source: source,
      externalOfferId: externalOfferId,
      localOfferId: localOfferId,
    );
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
    String? localOfferId,
  }) {
    final fp = _build(
      ride,
      source: source,
      externalOfferId: externalOfferId,
      localOfferId: localOfferId,
    );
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
    String? localOfferId,
  }) {
    final platform = canonicalOfferPlatform(ride.platformName);
    final isUber = platform == 'Uber';
    return _OfferFingerprint(
      source: source,
      platform: platform,
      recordedAt: _now(),
      valueCents: ride.grossValueCents,
      totalKm: ride.totalKm,
      totalMinutes: (ride.totalTimeSeconds / 60).round(),
      origin: _parseAddress(ride.originAddress ?? '', isUber),
      destination: _parseAddress(ride.destinationAddress ?? '', isUber),
      passenger: _normalizePlain(ride.passengerName ?? ''),
      externalOfferId: (externalOfferId ?? '').trim(),
      localOfferId: (localOfferId ?? '').trim(),
    );
  }

  bool _matches(_OfferFingerprint prev, _OfferFingerprint curr) {
    if (prev.source != curr.source || prev.platform != curr.platform) {
      return false;
    }
    if (prev.localOfferId.isNotEmpty &&
        curr.localOfferId.isNotEmpty &&
        prev.localOfferId == curr.localOfferId) {
      return true;
    }
    if (prev.externalOfferId.isNotEmpty && curr.externalOfferId.isNotEmpty) {
      return prev.externalOfferId == curr.externalOfferId;
    }
    final priceTolerance = curr.platform == 'MoveSj' ? 10 : 0;
    if (curr.valueCents <= 0 ||
        (prev.valueCents - curr.valueCents).abs() > priceTolerance) {
      return false;
    }
    final kmTolerance = curr.platform == 'MoveSj' ? 0.25 : 0.30;
    final minTolerance = curr.platform == 'MoveSj' ? 2 : 1;
    if ((prev.totalKm - curr.totalKm).abs() > kmTolerance ||
        (prev.totalMinutes - curr.totalMinutes).abs() > minTolerance) {
      return false;
    }
    if (prev.origin.normalized.isEmpty &&
        curr.origin.normalized.isEmpty &&
        prev.destination.normalized.isEmpty &&
        curr.destination.normalized.isEmpty) {
      return prev.totalKm == curr.totalKm &&
          prev.totalMinutes == curr.totalMinutes &&
          prev.passenger == curr.passenger;
    }
    return _addressesMatch(prev.origin, curr.origin) &&
        _addressesMatch(prev.destination, curr.destination);
  }

  bool _addressesMatch(_ParsedAddress left, _ParsedAddress right) {
    if (left.normalized.isEmpty || right.normalized.isEmpty) return false;
    if (left.normalized == right.normalized) return true;
    if (left.houseNumber != null &&
        right.houseNumber != null &&
        left.houseNumber != right.houseNumber) {
      return false;
    }
    if (_isSafeTruncated(left, right)) return true;
    return _sameStreetLocalityNoise(left, right);
  }

  bool _isSafeTruncated(_ParsedAddress left, _ParsedAddress right) {
    final shorter =
        left.normalized.length <= right.normalized.length ? left : right;
    final longer = identical(shorter, left) ? right : left;
    final s = shorter.normalized;
    final l = longer.normalized;
    if (!l.startsWith('$s ')) return false;

    final remainder = l.substring(s.length).trim();
    final firstToken = remainder.split(' ').first;
    if (shorter.houseNumber == null && _numericToken.hasMatch(firstToken)) {
      return false;
    }
    final hasNumberedPrefix =
        s.length >= 8 &&
        RegExp(r'[a-z]').hasMatch(s) &&
        RegExp(r'[0-9]').hasMatch(s);
    return hasNumberedPrefix || shorter.meaningfulTokens.length >= 2;
  }

  bool _sameStreetLocalityNoise(_ParsedAddress left, _ParsedAddress right) {
    final shared = _resolveSharedStreet(left, right);
    if (shared == null || shared.length < 8) return false;

    final tailA = _stripHousePrefix(
      left.normalized.substring(shared.length).trim(),
      left.houseNumber,
    );
    final tailB = _stripHousePrefix(
      right.normalized.substring(shared.length).trim(),
      right.houseNumber,
    );
    if (tailA.length < 5 || tailB.length < 5) return false;
    if (_digitsOnly(tailA) != _digitsOnly(tailB)) return false;
    if (tailA == tailB) return true;
    if ((tailA.length - tailB.length).abs() <= 1 &&
        _weightedOcrDistance(tailA, tailB) <= 1.0) {
      return true;
    }
    if (_tokenSetRatio(tailA, tailB) >= 0.90) {
      final setB = tailB.split(' ').toSet();
      return tailA
          .split(' ')
          .any((t) => t.length >= 4 && !_ignoredTokens.contains(t) && setB.contains(t));
    }
    return false;
  }

  String? _resolveSharedStreet(_ParsedAddress left, _ParsedAddress right) {
    if (left.streetPrefix.isNotEmpty && right.streetPrefix.isNotEmpty) {
      return left.streetPrefix == right.streetPrefix ? left.streetPrefix : null;
    }
    final known =
        left.streetPrefix.isNotEmpty ? left.streetPrefix : right.streetPrefix;
    if (known.length < 8) return null;
    final other =
        left.streetPrefix.isEmpty ? left.normalized : right.normalized;
    return other.startsWith('$known ') ? known : null;
  }

  String _stripHousePrefix(String tail, String? houseNumber) {
    if (houseNumber == null) return tail;
    if (tail == houseNumber) return '';
    if (tail.startsWith('$houseNumber ')) {
      return tail.substring(houseNumber.length).trim();
    }
    return tail;
  }

  _ParsedAddress _parseAddress(String raw, bool isUber) {
    final normalized = _normalizeAddress(raw, isUber);
    if (normalized.isEmpty) {
      return const _ParsedAddress(
        normalized: '',
        streetPrefix: '',
        houseNumber: null,
        meaningfulTokens: {},
      );
    }
    final segment = _extractStreetSegment(raw, isUber);
    final normSeg = _normalizeAddress(segment, isUber);
    final segTokens = normSeg.split(' ').where((t) => t.isNotEmpty).toList();
    final houseIdx = _findHouseNumberIndex(segTokens);
    final houseNumber = houseIdx != null ? segTokens[houseIdx] : null;
    final streetPrefix = (houseIdx != null && houseIdx > 0)
        ? segTokens.take(houseIdx).join(' ')
        : (raw.contains(',') || raw.contains(' - ') ? normSeg : '');
    final meaningful = normalized
        .split(' ')
        .where((t) => t.length >= 3 && !_ignoredTokens.contains(t))
        .toSet();
    return _ParsedAddress(
      normalized: normalized,
      streetPrefix: streetPrefix,
      houseNumber: houseNumber,
      meaningfulTokens: meaningful,
    );
  }

  String _extractStreetSegment(String raw, bool isUber) {
    final source = isUber ? raw.replaceAll(_rawStatusRegex, ' ').trim() : raw;
    final hasComma = source.contains(',');
    final hasDash = source.contains(' - ');
    final beforeComma = source.split(',').first;
    final beforeDash = source.split(' - ').first;
    if (hasComma && hasDash) {
      return beforeComma.length <= beforeDash.length
          ? beforeComma.trim()
          : beforeDash.trim();
    }
    if (hasComma) return beforeComma.trim();
    if (hasDash) return beforeDash.trim();
    return source.trim();
  }

  int? _findHouseNumberIndex(List<String> tokens) {
    for (var i = 1; i < tokens.length; i++) {
      if (!_numericToken.hasMatch(tokens[i])) continue;
      if (i + 1 < tokens.length && tokens[i + 1] == 'de') continue;
      return i;
    }
    return null;
  }

  String _normalizeAddress(String raw, bool isUber) {
    var text = _normalizePlain(raw)
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (isUber) {
      while (_statusPrefixes.hasMatch(text)) {
        text = text.replaceFirst(_statusPrefixes, '').trim();
      }
    }
    text = text.replaceFirst(_isolatedLeadingNoise, '').trim();
    const replacements = <String, String>{
      r'\b(?:r|ra)\b': 'rua',
      r'\b(?:av|avda|ave)\b': 'avenida',
      r'\b(?:pca|prc)\b': 'praca',
      r'\bal\b': 'alameda',
      r'\b(?:tv|trav)\b': 'travessa',
      r'\brod\b': 'rodovia',
      r'\bsta\b': 'santa',
      r'\bsto\b': 'santo',
      r'\bdr\b': 'doutor',
      r'\bs\s+n\b': 'sn',
    };
    replacements.forEach((pattern, target) {
      text = text.replaceAll(RegExp(pattern), target);
    });
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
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

  String _digitsOnly(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  double _weightedOcrDistance(String source, String target) {
    final dp = List.generate(
      source.length + 1,
      (_) => List<double>.filled(target.length + 1, 0),
    );
    for (var i = 0; i <= source.length; i++) {
      dp[i][0] = i.toDouble();
    }
    for (var j = 0; j <= target.length; j++) {
      dp[0][j] = j.toDouble();
    }
    for (var i = 1; i <= source.length; i++) {
      for (var j = 1; j <= target.length; j++) {
        final c1 = source[i - 1];
        final c2 = target[j - 1];
        final subCost = c1 == c2
            ? 0.0
            : (_ocrConfusions.contains('$c1$c2') ? 0.25 : 1.0);
        final del = dp[i - 1][j] + 1.0;
        final ins = dp[i][j - 1] + 1.0;
        final sub = dp[i - 1][j - 1] + subCost;
        dp[i][j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
    }
    return dp[source.length][target.length];
  }

  double _tokenSetRatio(String left, String right) {
    final t1 = left.split(' ').where((t) => t.isNotEmpty).toSet();
    final t2 = right.split(' ').where((t) => t.isNotEmpty).toSet();
    if (t1.isEmpty || t2.isEmpty) return 0.0;
    final inter = t1.intersection(t2).toList()..sort();
    final s1 = t1.toList()..sort();
    final s2 = t2.toList()..sort();
    final strInter = inter.join(' ');
    final str1 = s1.join(' ');
    final str2 = s2.join(' ');
    final r1 = _ratio(strInter, str1);
    final r2 = _ratio(strInter, str2);
    final r3 = _ratio(str1, str2);
    return r1 > r2 ? (r1 > r3 ? r1 : r3) : (r2 > r3 ? r2 : r3);
  }

  double _ratio(String a, String b) {
    if (a.isEmpty && b.isEmpty) return 1.0;
    final maxLen = a.length > b.length ? a.length : b.length;
    if (maxLen == 0) return 0.0;
    final sim = maxLen - _weightedOcrDistance(a, b);
    return (sim < 0 ? 0.0 : sim) / maxLen;
  }
}

import 'recent_offer_cache.dart';

/// Session-only recognition. No OCR frame, passenger name or payment is retained.
class PickupTracker {
  PickupTracker(this.cache, {required this.isPending, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final RecentOfferCache cache;
  final Future<bool> Function(RecentOffer) isPending;
  final DateTime Function() _now;
  final _conflicts = <int>{};
  RecentOffer? _active;
  RecentOffer? get active => _active;
  DateTime? startedAt;
  int _detections = 0;
  int _matches = 0;
  int _errors = 0;
  int _generation = 0;
  String? _lastRejection;
  String? _lastPlatform;
  bool _checking = false;

  Future<void> observe(Object? signal) async {
    if (_active != null || _checking) return;
    final generation = _generation;
    try {
      if (signal is! Map) throw const FormatException();
      final platform = signal['platform'] as String;
      if (platform != 'Uber' && platform != '99') return;
      final photo = signal['photo'] as bool;
      _detections++;
      _lastPlatform = platform;
      final offers = cache
          .recent(platform)
          .where((o) => o.fromPhotos == photo)
          .toList();
      if (_conflicts.isNotEmpty) {
        _conflicts.retainAll(cache.recent('Uber').map((o) => o.id));
      }
      if (offers.isEmpty) {
        _lastRejection = 'Nenhuma oferta recente da mesma fonte';
        return;
      }

      final address = signal['address'] as String?;
      final minutes = signal['minutes'] as int?;
      final km = (signal['km'] as num?)?.toDouble();
      final List<RecentOffer> matches;
      if (platform == 'Uber' && address != null) {
        final key = _street(address);
        if (key == null) {
          _lastRejection = 'Endereço de embarque incompleto';
          return;
        }
        matches = offers.where((o) => _street(o.origin) == key).toList();
        // A subsequent ETA must not override a conflicting or ambiguous pickup panel.
        if (matches.length != 1) {
          _conflicts.addAll(offers.map((o) => o.id));
        }
      } else if (minutes != null &&
          minutes > 0 &&
          km != null &&
          km.isFinite &&
          km > 0) {
        if (offers.any((o) => o.pickup == null || _conflicts.contains(o.id))) {
          _lastRejection = 'Embarque incompleto ou endereço conflitante';
          return;
        }
        matches = offers.where((offer) {
          final leg = offer.pickup!;
          return leg.minutes > 0 &&
              leg.km > 0 &&
              minutes >= leg.minutes - 2 &&
              minutes <= leg.minutes + 1 &&
              km >= leg.km - (leg.km * 0.25).clamp(0.025, 0.251) &&
              km <= leg.km + (leg.km * 0.1).clamp(0.01, 0.101);
        }).toList();
        if (matches.length == 1) {
          final age = _now().difference(matches.single.detectedAt);
          if (age.isNegative || age > const Duration(seconds: 45)) {
            _lastRejection =
                'Oferta com mais de 45 s para comparação por medidas';
            return;
          }
        }
      } else {
        _lastRejection =
            'Faltam endereço confirmado ou tempo e distância juntos';
        return;
      }
      if (matches.length != 1) {
        _lastRejection = matches.isEmpty
            ? (address != null
                  ? 'Endereço de embarque diferente'
                  : 'Medidas de embarque incompatíveis')
            : 'Mais de uma oferta compatível';
        return;
      }

      final offer = matches.single;
      _checking = true;
      final pending = await isPending(offer);
      if (generation != _generation) return;
      final current = cache
          .recent(platform)
          .where((o) => o.fromPhotos == photo);
      if (!pending ||
          current.length != offers.length ||
          !current.every(offers.contains)) {
        _lastRejection = 'Oferta alterada, expirada ou já encerrada';
        return;
      }
      _active = offer;
      startedAt = _now();
      _matches++;
      _lastRejection = null;
    } catch (_) {
      _errors++;
      _lastRejection = 'Falha ao conferir a oferta';
    } finally {
      if (generation == _generation) _checking = false;
    }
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

  String get summary {
    final offer = _active;
    final status = offer == null
        ? 'Nenhuma'
        : '${offer.platform} · R\$ ${(offer.valueCents / 100).toStringAsFixed(2).replaceAll('.', ',')}'
              '${offer.fromPhotos ? ' · Google Fotos' : ''}';
    return 'Navegações detectadas: $_detections${_lastPlatform == null ? '' : ' · $_lastPlatform'}\n'
        'Correspondências confirmadas: $_matches\n'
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
    _conflicts.clear();
    cache.clear();
  }
}

import 'dart:async';

import 'package:direcao_financeira_mobile/app/core/accessibility/pickup_tracker.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/recent_offer_cache.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 23);
  late RecentOfferCache cache;
  late PickupTracker tracker;
  const street = 'Rua Vinte e Um de Abril, 480 - Colônia do Marçal';
  const preview = {
    'platform': 'Uber',
    'photo': true,
    'address': 'rua vinte e um de abril, 480',
  };
  const footer = {'platform': 'Uber', 'photo': true, 'minutes': 6, 'km': 2.2};

  void offer(
    int id, {
    String origin = street,
    String platform = 'Uber',
    bool photo = true,
    int age = 0,
    double km = 2.2,
  }) {
    cache.remember(
      id,
      DetectedRideDraftEntity(
        platformName: platform,
        detectedAt: now.subtract(Duration(seconds: age)),
        paymentMethod: '',
        grossValueCents: 2020,
        netProfitCents: 0,
        totalKm: km + 4.4,
        totalTimeSeconds: 1080,
        gainPerKmCents: 306,
        gainPerHourCents: 6733,
        originAddress: origin,
        destinationAddress: 'Tiradentes',
      ),
      {
        'pickup_minutes': 7,
        'pickup_km': km,
        'trip_minutes': 11,
        'trip_km': 4.4,
      },
      fromPhotos: photo,
    );
  }

  setUp(() {
    cache = RecentOfferCache(now: () => now);
    tracker = PickupTracker(
      cache,
      now: () => now,
      isPending: (_) async => true,
    );
  });
  tearDown(() => tracker.reset());

  test(
    'painel postal escolhe o ID correto mesmo sem ser a última oferta',
    () async {
      offer(-10);
      offer(-11, origin: 'Rua Caetana Gatti');
      await tracker.observe(preview);
      expect(tracker.active?.id, -10);
      expect(tracker.summary, contains('20,20'));
      expect(tracker.summary, isNot(contains('Abril')));
    },
  );

  test('rodapé tolera deslocamento e nova oferta não troca a ativa', () async {
    offer(-1);
    await tracker.observe(footer);
    expect(tracker.active?.id, -1);
    offer(-2, platform: '99');
    await tracker.observe({...footer, 'platform': '99'});
    expect(tracker.active?.id, -1);
    expect(cache.recent('99'), hasLength(1));
    tracker.reset();
    expect(tracker.active, isNull);
    expect(cache.recent('Uber'), isEmpty);
  });

  test(
    'endereço conflitante veta o rodapé posterior dos prints enviados',
    () async {
      offer(-1, origin: 'Rua Caetana Gatti, Colônia do Marçal');
      await tracker.observe(preview);
      expect(tracker.active, isNull);
      await tracker.observe(footer);
      expect(tracker.active, isNull);
      expect(tracker.summary, contains('conflitante'));
    },
  );

  test(
    'não confunde números, ofertas ambíguas ou sinais incompletos',
    () async {
      offer(-1, origin: 'Rua Vinte e Um de Abril, 4800');
      offer(-2, origin: 'Rua Caetana Gatti');
      await tracker.observe(footer);
      expect(tracker.summary, contains('Mais de uma'));
      await tracker.observe(preview);
      expect(tracker.active, isNull);
      await tracker.observe({'platform': 'Uber', 'photo': true});
      expect(tracker.active, isNull);
    },
  );

  test('separa teste de oferta ao vivo e regras da 99', () async {
    offer(-1, photo: false);
    offer(-2, platform: '99');
    await tracker.observe(footer);
    expect(tracker.active, isNull);
    await tracker.observe({...footer, 'platform': '99'});
    expect(tracker.active?.id, -2);
  });

  test('rejeita medidas incompatíveis e não usa ofertas antigas', () async {
    offer(-1);
    await tracker.observe({...footer, 'km': 3.2});
    await tracker.observe({...footer, 'minutes': 11});
    expect(tracker.active, isNull);
    tracker.reset();
    offer(-2, age: 46);
    await tracker.observe(footer);
    expect(tracker.active, isNull);
    tracker.reset();
    offer(-3, age: 90);
    await tracker.observe(preview);
    expect(tracker.active, isNull);
  });

  test(
    'não ativa se a pendência não existir ou a leitura local falhar',
    () async {
      offer(-1);
      for (final failRead in [false, true]) {
        tracker = PickupTracker(
          cache,
          now: () => now,
          isPending: (_) async {
            if (failRead) throw StateError('erro');
            return false;
          },
        );
        await tracker.observe(footer);
        expect(tracker.active, isNull);
        expect(
          tracker.summary,
          contains(failRead ? 'Falhas de identificação: 1' : 'encerrada'),
        );
      }
    },
  );

  test('uma nova oferta durante a consulta invalida a decisão', () async {
    final saved = Completer<bool>();
    tracker = PickupTracker(
      cache,
      now: () => now,
      isPending: (_) => saved.future,
    );
    offer(-1);
    final checking = tracker.observe(footer);
    offer(-2);
    saved.complete(true);
    await checking;
    expect(tracker.active, isNull);
  });

  test('navegação externa (Waze/Maps) casa oferta da 99 entre candidatas', () async {
    offer(-10, platform: 'Uber', photo: false, km: 5.0);
    offer(-20, platform: '99', photo: false, km: 1.5);
    final result = await tracker.observeWithResult({
      'platform': 'Waze',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['Uber', '99'],
      'minutes': 6,
      'km': 1.4,
    });
    expect(result.isMatched, isTrue);
    expect(result.offer?.id, -20);
    expect(result.offer?.platform, '99');
  });

  test('navegação externa reporta ambiguidade quando Uber e 99 têm medidas compatíveis', () async {
    offer(-10, platform: 'Uber', photo: false, km: 2.2);
    offer(-20, platform: '99', photo: false, km: 2.2);
    final result = await tracker.observeWithResult({
      'platform': 'GoogleMaps',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['Uber', '99'],
      'minutes': 6,
      'km': 2.2,
    });
    expect(result.isAmbiguous, isTrue);
    expect(result.candidates.map((o) => o.id), containsAll([-10, -20]));
  });

  test('navegação externa ignora ofertas acima de 90s e rejeita candidata sem trechos dentro de 90s', () async {
    offer(-1, platform: 'Uber', photo: false, age: 95, km: 2.2);
    offer(-2, platform: '99', photo: false, age: 10, km: 2.2);
    final matched = await tracker.observeWithResult({
      'platform': 'Waze',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['Uber', '99'],
      'minutes': 6,
      'km': 2.2,
    });
    expect(matched.isMatched, isTrue);
    expect(matched.offer?.id, -2);

    tracker.reset();
    cache.remember(
      -3,
      DetectedRideDraftEntity(
        platformName: 'MoveSj',
        detectedAt: now.subtract(const Duration(seconds: 10)),
        paymentMethod: '',
        grossValueCents: 1200,
        netProfitCents: 0,
        totalKm: 5.0,
        totalTimeSeconds: 900,
        gainPerKmCents: 240,
        gainPerHourCents: 4800,
        originAddress: 'Centro',
        destinationAddress: 'Rodoviária',
      ),
      null,
      fromPhotos: false,
    );
    offer(-4, platform: '99', photo: false, age: 10, km: 2.2);
    final rejected = await tracker.observeWithResult({
      'platform': 'Waze',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['MoveSj', '99'],
      'minutes': 6,
      'km': 2.2,
    });
    expect(rejected.status, PickupMatchStatus.unmatched);
    expect(rejected.reason, contains('incompleto'));
  });

  test('navegação externa usa janela de 90s e tolerância de recálculo (Maps/Waze)', () async {
    cache.remember(
      -50,
      DetectedRideDraftEntity(
        platformName: '99',
        detectedAt: now.subtract(const Duration(seconds: 75)),
        paymentMethod: '',
        grossValueCents: 2209,
        netProfitCents: 0,
        totalKm: 12.0,
        totalTimeSeconds: 1800,
        gainPerKmCents: 184,
        gainPerHourCents: 4418,
        originAddress: 'R. Edmundo Loures',
        destinationAddress: 'Centro',
      ),
      {
        'pickup_minutes': 15,
        'pickup_km': 6.5,
        'trip_minutes': 15,
        'trip_km': 5.5,
      },
      fromPhotos: false,
    );

    final matchedWaze = await tracker.observeWithResult({
      'platform': 'Waze',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['99'],
      'minutes': 18,
      'km': 7.0,
    });
    expect(matchedWaze.isMatched, isTrue);
    expect(matchedWaze.offer?.id, -50);

    tracker.reset();
    offer(-51, platform: '99', photo: false, age: 75, km: 2.2);
    final nativeRejected = await tracker.observeWithResult({
      'platform': '99',
      'photo': false,
      'minutes': 6,
      'km': 2.2,
    });
    expect(nativeRejected.status, PickupMatchStatus.unmatched);
    expect(nativeRejected.reason, contains('45 s'));
  });

  test('navegação externa prefere match estrito antes da faixa ampliada e detecta ambiguidade na ampliada', () async {
    offer(-60, platform: 'Uber', photo: false, age: 10, km: 2.2);
    offer(-61, platform: '99', photo: false, age: 10, km: 1.5);
    final strictHit = await tracker.observeWithResult({
      'platform': 'GoogleMaps',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['Uber', '99'],
      'minutes': 7,
      'km': 2.2,
    });
    expect(strictHit.isMatched, isTrue);
    expect(strictHit.offer?.id, -60);

    tracker.reset();
    cache.remember(
      -62,
      DetectedRideDraftEntity(
        platformName: 'Uber',
        detectedAt: now.subtract(const Duration(seconds: 10)),
        paymentMethod: '',
        grossValueCents: 2200,
        netProfitCents: 0,
        totalKm: 12.0,
        totalTimeSeconds: 1800,
        gainPerKmCents: 183,
        gainPerHourCents: 4400,
        originAddress: 'Origem A',
        destinationAddress: 'Destino A',
      ),
      {
        'pickup_minutes': 15,
        'pickup_km': 6.4,
        'trip_minutes': 15,
        'trip_km': 5.6,
      },
      fromPhotos: false,
    );
    cache.remember(
      -63,
      DetectedRideDraftEntity(
        platformName: '99',
        detectedAt: now.subtract(const Duration(seconds: 10)),
        paymentMethod: '',
        grossValueCents: 2100,
        netProfitCents: 0,
        totalKm: 12.0,
        totalTimeSeconds: 1800,
        gainPerKmCents: 175,
        gainPerHourCents: 4200,
        originAddress: 'Origem B',
        destinationAddress: 'Destino B',
      ),
      {
        'pickup_minutes': 16,
        'pickup_km': 7.5,
        'trip_minutes': 14,
        'trip_km': 4.5,
      },
      fromPhotos: false,
    );
    final wideAmbiguous = await tracker.observeWithResult({
      'platform': 'Waze',
      'photo': false,
      'external_nav': true,
      'candidate_platforms': ['Uber', '99'],
      'minutes': 19,
      'km': 7.0,
    });
    expect(wideAmbiguous.isAmbiguous, isTrue);
    expect(wideAmbiguous.candidates.map((o) => o.id), containsAll([-62, -63]));
  });
}

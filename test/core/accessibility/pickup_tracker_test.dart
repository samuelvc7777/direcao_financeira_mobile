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
}

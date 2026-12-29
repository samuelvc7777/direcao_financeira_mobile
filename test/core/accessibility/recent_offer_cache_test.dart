import 'package:direcao_financeira_mobile/app/core/accessibility/recent_offer_cache.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 23);
  late RecentOfferCache cache;

  DetectedRideDraftEntity draft(String app, {int age = 0}) =>
      DetectedRideDraftEntity(
        platformName: app,
        detectedAt: now.subtract(Duration(seconds: age)),
        paymentMethod: '',
        grossValueCents: 1500,
        netProfitCents: 0,
        totalKm: 8.2,
        totalTimeSeconds: 1140,
        gainPerKmCents: 183,
        gainPerHourCents: 4737,
        originAddress: 'Origem',
        destinationAddress: 'Destino',
        passengerName: 'Passageiro',
      );
  const legs = {
    'pickup_km': 2.2,
    'pickup_minutes': 7,
    'trip_km': 6,
    'trip_minutes': 12,
  };

  setUp(() => cache = RecentOfferCache(now: () => now));
  tearDown(() => cache.clear());

  test('mantém o ID salvo e os trechos sem expor dados no diagnóstico', () {
    cache.remember(-123, draft('Uber'), legs);
    cache.remember(-123, draft('Uber'), legs);
    final offer = cache.recent('Uber').single;
    expect(offer.id, -123);
    expect(offer.valueCents, 1500);
    expect(offer.pickup, (km: 2.2, minutes: 7));
    expect(offer.trip, (km: 6.0, minutes: 12));
    expect(offer.origin, 'Origem');
    expect(offer.destination, 'Destino');
    expect(cache.summary, contains('Uber: 1 · Com os dois trechos: 1'));
    expect(cache.summary, isNot(matches('Origem|Destino|Passageiro|123')));
  });

  test('limite independente por plataforma e ordem de detecção', () {
    cache.remember(-50, draft('99'), legs);
    for (var i = 1; i <= 9; i++) {
      cache.remember(-i, draft('Uber', age: i), legs);
    }
    expect(cache.recent('99').single.id, -50);
    expect(cache.recent('Uber'), hasLength(8));
    expect(cache.recent('Uber').first.id, -8);
  });

  test('ignora filas antigas, horários futuros, IDs remotos e outros apps', () {
    cache.remember(-1, draft('Uber', age: 90), legs);
    cache.remember(-2, draft('Uber', age: -5), legs);
    cache.remember(2, draft('Uber'), legs);
    cache.remember(-3, draft('OutroApp'), legs);
    expect(cache.recent('Uber'), isEmpty);
    expect(cache.recent('OutroApp'), isEmpty);
    cache.remember(-4, draft('MoveSj'), legs);
    cache.remember(-5, draft('MeLevaSJ'), legs);
    expect(cache.recent('MoveSj').single.id, -4);
    expect(cache.recent('MeLevaSJ').single.id, -5);
  });

  test('metadados inválidos não impedem guardar a oferta', () {
    cache.remember(-1, draft('99'), {'pickup_minutes': '7'});
    expect(cache.recent('99').single.pickup, isNull);
    expect(cache.summary, contains('Falhas do cache: 1'));
  });

  testWidgets('expira automaticamente pelo horário original', (tester) async {
    final start = tester.binding.clock.now();
    final old = RecentOfferCache(
      now: () => now.add(tester.binding.clock.now().difference(start)),
    );
    old.remember(-1, draft('99', age: 89), legs);
    old.remember(-2, draft('Uber'), legs);
    await tester.pump(const Duration(seconds: 1));
    expect(old.recent('99'), isEmpty);
    expect(old.recent('Uber'), hasLength(1));
    await tester.pump(const Duration(seconds: 89));
    expect(old.recent('Uber'), isEmpty);
  });
}

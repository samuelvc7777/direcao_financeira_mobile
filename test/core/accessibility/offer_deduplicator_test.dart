import 'package:direcao_financeira_mobile/app/core/accessibility/offer_deduplicator.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/offer_models.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseTime = DateTime(2026, 12, 29, 12, 0, 0);

  DetectedRideDraftEntity draft({
    required String platform,
    int cents = 1580,
    double km = 6.5,
    int seconds = 1200,
    String origin = 'Rua da Prata, 100 - Centro',
    String destination = 'Av. Leite de Castro, 50 - Fabricas',
    String? passenger,
    DateTime? detectedAt,
  }) => DetectedRideDraftEntity(
    platformName: platform,
    detectedAt: detectedAt ?? baseTime,
    paymentMethod: 'APP',
    grossValueCents: cents,
    netProfitCents: 0,
    totalKm: km,
    totalTimeSeconds: seconds,
    gainPerKmCents: km > 0 ? (cents / km).round() : 0,
    gainPerHourCents: seconds > 0 ? (cents * 3600 / seconds).round() : 0,
    originAddress: origin,
    destinationAddress: destination,
    passengerName: passenger,
  );

  test('dedupe independente por plataforma nunca mistura Uber, 99, MoveSj e MeLevaSJ', () {
    final deduper = OfferDeduplicator(now: () => baseTime);
    for (final p in ['Uber', '99', 'MoveSj', 'MeLevaSJ']) {
      final d = draft(platform: p);
      expect(deduper.isDuplicate(d, source: OfferSource.live), isFalse);
      deduper.remember(d, source: OfferSource.live);
    }
    for (final p in ['Uber', '99', 'MoveSj', 'MeLevaSJ']) {
      expect(deduper.isDuplicate(draft(platform: p), source: OfferSource.live), isTrue);
    }
  });

  test('isola Google Fotos e simulação do fluxo real', () {
    final deduper = OfferDeduplicator(now: () => baseTime);
    final d = draft(platform: 'Uber', cents: 2020, km: 6.6, seconds: 1080);
    deduper.remember(d, source: OfferSource.googlePhotos);
    expect(deduper.isDuplicate(d, source: OfferSource.live), isFalse);
    expect(deduper.isDuplicate(d, source: OfferSource.googlePhotos), isTrue);
  });

  test('tolera ruido OCR de bairro/pontuacao e preserva ofertas legitimas com mesmo valor', () {
    final deduper = OfferDeduplicator(now: () => baseTime);
    final original = draft(platform: '99', cents: 1580, km: 6.5, seconds: 660);
    deduper.remember(original, source: OfferSource.live);

    final noisy = draft(
      platform: '99',
      cents: 1580,
      km: 6.5,
      seconds: 660,
      origin: 'Rua da Prata, 100 - Centros',
      destination: 'Av. Leite de Castro, 50 - Fabricas.',
    );
    expect(deduper.isDuplicate(noisy, source: OfferSource.live), isTrue);

    final distinct = draft(
      platform: '99',
      cents: 1580,
      km: 6.5,
      seconds: 660,
      origin: 'Rua das Acacias, 200 - Tijuco',
      destination: 'Av. Leite de Castro, 50 - Fabricas',
    );
    expect(deduper.isDuplicate(distinct, source: OfferSource.live), isFalse);
  });

  test('externalOfferId distinto preserva duas ofertas identicas', () {
    final deduper = OfferDeduplicator(now: () => baseTime);
    final d = draft(platform: 'Uber');
    deduper.remember(d, source: OfferSource.live, externalOfferId: 'abc-1');
    expect(
      deduper.isDuplicate(d, source: OfferSource.live, externalOfferId: 'abc-2'),
      isFalse,
    );
    expect(
      deduper.isDuplicate(d, source: OfferSource.live, externalOfferId: 'abc-1'),
      isTrue,
    );
  });

  test('dez eventos consecutivos da mesma oferta passam apenas uma vez', () {
    var clock = baseTime;
    final deduper = OfferDeduplicator(now: () => clock);
    final d = draft(platform: 'Uber', cents: 2020, km: 6.6, seconds: 1080);
    var saved = 0;
    for (var i = 0; i < 10; i++) {
      clock = baseTime.add(Duration(milliseconds: i * 400));
      if (!deduper.isDuplicate(d, source: OfferSource.live)) {
        deduper.remember(d, source: OfferSource.live);
        saved++;
      }
    }
    expect(saved, 1);
  });

  test('deduplica endereco sem numero truncado e abreviacoes brasileiras sem misturar numeros', () {
    final deduper = OfferDeduplicator(now: () => baseTime);
    final original = draft(
      platform: 'Uber',
      cents: 2020,
      km: 6.6,
      seconds: 1080,
      origin: 'Rua Caetana Gatti, Colônia do Marçal, São João del Rei',
      destination: 'Avenida Presidente Castelo Branco, Tiradentes (Rural), Tiradentes',
    );
    deduper.remember(original, source: OfferSource.live);

    final reread = draft(
      platform: 'Uber',
      cents: 2020,
      km: 6.6,
      seconds: 1080,
      origin: 'R. Caetana Gatti, Colônia do Marçal',
      destination: 'Av. Presidente Castelo Branco',
    );
    expect(deduper.isDuplicate(reread, source: OfferSource.live), isTrue);

    final numberedA = draft(
      platform: 'Uber',
      cents: 1550,
      km: 8.2,
      seconds: 1140,
      origin: 'Rua Comendador Bastos, 12 - Centro',
      destination: 'Av. Brasil, 42 - Centro',
    );
    deduper.remember(numberedA, source: OfferSource.live);

    final numberedB = draft(
      platform: 'Uber',
      cents: 1550,
      km: 8.2,
      seconds: 1140,
      origin: 'Rua Comendador Bastos, 12 - Centro',
      destination: 'Av. Brasil, 420 - Centro',
    );
    final differentStreet = draft(
      platform: 'Uber',
      cents: 1550,
      km: 8.2,
      seconds: 1140,
      origin: 'Rua Comendador Barros, 12 - Centro',
      destination: 'Av. Brasil, 42 - Centro',
    );
    expect(deduper.isDuplicate(numberedB, source: OfferSource.live), isFalse);
    expect(deduper.isDuplicate(differentStreet, source: OfferSource.live), isFalse);
  });
}

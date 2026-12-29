import 'package:direcao_financeira_mobile/app/core/accessibility/offer_comparison_controller.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/offer_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = DateTime(2026, 12, 29, 12, 0, 0);

  TrackedOffer offer({
    required String localId,
    required String platform,
    required int cents,
    required double km,
    required int minutes,
    double? rating = 4.9,
    DateTime? detectedAt,
  }) => TrackedOffer(
    localOfferId: localId,
    rideId: -localId.hashCode.abs(),
    platform: platform,
    source: OfferSource.live,
    detectedAt: detectedAt ?? base,
    grossValueCents: cents,
    totalKm: km,
    totalMinutes: minutes,
    passengerRating: rating,
  );

  test('compara ofertas simultaneas, destaca melhor e respeita expiracao independente', () {
    var now = base;
    final ctrl = OfferComparisonController(
      now: () => now,
      displayDuration: const Duration(seconds: 10),
    );
    ctrl.addOffer(offer(localId: 'u1', platform: 'Uber', cents: 2020, km: 6.6, minutes: 18));
    expect(ctrl.snapshot().isMulti, isFalse);

    now = base.add(const Duration(seconds: 4));
    ctrl.addOffer(
      offer(localId: 'n1', platform: '99', cents: 1580, km: 6.5, minutes: 20, detectedAt: now),
    );
    ctrl.addOffer(
      offer(localId: 'm1', platform: 'MoveSj', cents: 1250, km: 8.0, minutes: 25, detectedAt: now),
    );
    final multi = ctrl.snapshot();
    expect(multi.isMulti, isTrue);
    expect(multi.visible, hasLength(3));
    expect(multi.bestOfferId, 'u1');

    now = base.add(const Duration(seconds: 11));
    final afterFirstExpires = ctrl.snapshot();
    expect(afterFirstExpires.visible.map((e) => e.offer.localOfferId), ['n1', 'm1']);
  });

  test('limita 3 visiveis e nao aponta melhor quando dados sao insuficientes', () {
    final ctrl = OfferComparisonController(now: () => base);
    ctrl.addOffer(offer(localId: '1', platform: 'Uber', cents: 2020, km: 6.6, minutes: 18));
    ctrl.addOffer(offer(localId: '2', platform: '99', cents: 1800, km: 0, minutes: 0));
    ctrl.addOffer(offer(localId: '3', platform: 'MoveSj', cents: 1250, km: 8.0, minutes: 25));
    ctrl.addOffer(offer(localId: '4', platform: 'MeLevaSJ', cents: 1900, km: 7.0, minutes: 19));

    final snap = ctrl.snapshot();
    expect(snap.visible, hasLength(3));
    expect(snap.extraCount, 1);
    expect(snap.bestOfferId, isNull);
  });
}

import 'package:direcao_financeira_mobile/app/domain/services/ride_screenshot_metrics_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lê distância e duração e ignora tarifa e velocidade', () {
    final result = parseRideScreenshotMetrics(
      'R\$ 2,50/km\n35 km/h\n8,75 km\n21 minutos',
    );

    expect(result.rideKm, 8.75);
    expect(result.rideMinutes, 21);
    expect(result.pickupKm, isNull);
  });

  test('separa embarque e viagem no formato de duas etapas', () {
    final result = parseRideScreenshotMetrics(
      'UberX\n5 min (800 m)\nRua A\n18 min (7,4 km)\nRua B',
    );

    expect(result.pickupKm, 0.8);
    expect(result.pickupMinutes, 5);
    expect(result.rideKm, 7.4);
    expect(result.rideMinutes, 18);
  });

  test('deixa vazia a medida ausente e ignora números sem unidade', () {
    final result = parseRideScreenshotMetrics(
      'Rua 15, 343\nR\$ 11,25\nDuração 12 min',
    );

    expect(result.rideKm, isNull);
    expect(result.rideMinutes, 12);
  });

  test('não escolhe entre distâncias conflitantes', () {
    final result = parseRideScreenshotMetrics('3,5 km\n8 km\n25 min');

    expect(result.rideKm, isNull);
    expect(result.rideMinutes, 25);
  });
}

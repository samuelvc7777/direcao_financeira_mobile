import 'dart:io';

import 'package:direcao_financeira_mobile/app/core/network/api_error_mapper.dart';
import 'package:direcao_financeira_mobile/app/core/network/api_request_logger.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/i_ride_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/ride_local_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/repositories/ride_repository_impl.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/create_detected_ride_usecase.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

class _UnusedRemote extends Fake implements IRideDataSource {}

void main() {
  const storageName = 'ride_local_datasource_test';
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          return Directory.systemTemp.path;
        });
    await GetStorage.init(storageName);
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
  });

  setUp(() async {
    await GetStorage(storageName).erase();
  });

  tearDown(() async {
    await GetStorage(storageName).erase();
  });

  test('retorna o ID local correto mesmo com detecções simultâneas', () async {
    final local = RideLocalDataSourceImpl(storage: GetStorage(storageName));
    const mapper = ApiErrorMapper();
    final create = CreateDetectedRideUseCase(
      RideRepositoryImpl(
        _UnusedRemote(),
        localDataSource: local,
        apiErrorMapper: mapper,
        apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
      ),
    );
    final time = DateTime(2026, 12, 23);
    final ids = <int>{};
    for (final name in ['A', 'B']) {
      final result = await create(_draft(detectedAt: time, passengerName: name));
      final id = result.fold((error) => fail(error.message), (id) => id);
      expect(id, isNegative);
      expect(ids.add(id), isTrue);
      expect((await local.getPendingRideById(id))?.passenger, name);
    }
  });

  test(
    'preserva todas as corridas pendentes salvas em sequencia rapida',
    () async {
      final dataSource = RideLocalDataSourceImpl(
        storage: GetStorage(storageName),
      );
      final detectedAt = DateTime(2026, 5, 21, 10, 30);

      final saved = await Future.wait(
        List.generate(
          40,
          (index) => dataSource.savePendingRide(
            _draft(detectedAt: detectedAt, passengerName: 'Passageiro $index'),
          ),
        ),
      );

      final rides = await dataSource.getPendingRides();

      expect(saved, hasLength(40));
      expect(rides, hasLength(40));
      expect(rides.map((ride) => ride.id).toSet(), hasLength(40));
      expect(rides.map((ride) => ride.passenger), contains('Passageiro 39'));
    },
  );
}

DetectedRideDraftEntity _draft({
  required DateTime detectedAt,
  required String passengerName,
}) {
  return DetectedRideDraftEntity(
    platformName: 'MoveSj',
    detectedAt: detectedAt,
    paymentMethod: 'APP',
    grossValueCents: 2500,
    netProfitCents: 0,
    totalKm: 8.5,
    totalTimeSeconds: 900,
    gainPerKmCents: 294,
    gainPerHourCents: 10000,
    passengerName: passengerName,
    originAddress: 'Origem',
    destinationAddress: 'Destino',
  );
}

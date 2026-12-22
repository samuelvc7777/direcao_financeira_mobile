import 'dart:async';
import 'dart:io';

import 'package:direcao_financeira_mobile/app/core/accessibility/accessibility_controller.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/create_detected_ride_usecase.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/ride_status_use_cases.dart';
import 'package:get/get.dart';

import 'package:direcao_financeira_mobile/app/core/network/api_error_mapper.dart';
import 'package:direcao_financeira_mobile/app/core/network/api_request_logger.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/i_ride_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/repositories/ride_repository_impl.dart';

import 'package:direcao_financeira_mobile/app/data/datasources/ride_local_datasource.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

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

  test(
    'canal do overlay associa o ID salvo e só confirma após persistir',
    () async {
      const channel = MethodChannel('com.direcao_financeira/accessibility');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final native = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        native.add(call);
        if (call.method == 'isServiceEnabled') return true;
        return null;
      });
      final remote = _Remote()..fail = false;
      remote.gate.complete();
      final storage = GetStorage(storageName);
      const mapper = ApiErrorMapper();
      final repo = RideRepositoryImpl(
        remote,
        localDataSource: RideLocalDataSourceImpl(storage: storage),
        apiErrorMapper: mapper,
        apiRequestLogger: ApiRequestLogger(
          apiErrorMapper: mapper,
          enabled: false,
        ),
        onPendingChanged: AccessibilityController.pendingRideChanged,
      );
      Get.put(CreateDetectedRideUseCase(repo));
      Get.put(FinishRideUseCase(repo));
      final controller = AccessibilityController(storage: storage)..onInit();
      addTearDown(() {
        controller.onClose();
        Get.reset();
        channel.setMethodCallHandler(null);
        messenger.setMockMethodCallHandler(channel, null);
      });
      Future<Object?> send(String method, Map<String, dynamic> args) async {
        final response = Completer<Object?>();
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, args)),
          (bytes) => response.complete(channel.codec.decodeEnvelope(bytes!)),
        );
        return response.future;
      }

      await send('onRaceDetected', {
        'platform_name': '99',
        'detected_at_epoch_ms': 1798000000000,
        'valor_bruto': r'R$ 25,00',
        'km_total': 8.5,
        'minutos_total': 15,
        'origin_address': 'Rua das Flores, 10',
        'destination_address': 'Rua Brasil, 20',
        'passenger_name': 'Maria',
      });
      final link =
          native
                  .singleWhere((call) => call.method == 'pendingRideSaved')
                  .arguments
              as Map;
      expect(link['token'], 1798000000000);
      final id = link['id'] as int;
      expect(id, isNegative);
      expect(
        await send('finishActiveRide', {'id': id, 'payment': 'INVALID'}),
        false,
      );
      expect(remote.writes, isEmpty);
      expect(
        await send('finishActiveRide', {'id': id, 'payment': 'PIX'}),
        true,
      );
      expect(remote.writes.single, startsWith('FINISHED:PIX:'));
      expect(
        native
            .singleWhere((call) => call.method == 'pendingRideChanged')
            .arguments,
        id,
      );
    },
  );

  test(
    'finaliza somente a pendência identificada e bloqueia envio paralelo',
    () async {
      final local = RideLocalDataSourceImpl(storage: GetStorage(storageName));
      final remote = _Remote();
      final changed = <int>[];
      const mapper = ApiErrorMapper();
      final repo = RideRepositoryImpl(
        remote,
        localDataSource: local,
        apiErrorMapper: mapper,
        apiRequestLogger: ApiRequestLogger(
          apiErrorMapper: mapper,
          enabled: false,
        ),
        onPendingChanged: changed.add,
      );
      final date = DateTime(2026, 5, 21, 10, 30);
      final saved = await repo.createDetectedRide(
        _draft(detectedAt: date, passengerName: 'Aceita'),
      );
      final id = saved.getOrElse(() => throw StateError('Falha ao salvar'));
      final other = await local.savePendingRide(
        _draft(detectedAt: date, passengerName: 'Outra'),
      );
      final first = repo.finishRide(rideId: id, paymentMethod: 'PIX');
      expect(
        (await repo.finishRide(rideId: id, paymentMethod: 'CARD')).isLeft(),
        isTrue,
      );
      expect(
        (await repo.cancelRide(rideId: id, cancelReason: 'teste')).isLeft(),
        isTrue,
      );
      remote.gate.complete();
      expect((await first).isLeft(), isTrue);
      expect(await local.getPendingRideById(id), isNotNull);
      expect(changed, isEmpty);

      remote.fail = false;
      expect(
        (await repo.finishRide(rideId: id, paymentMethod: 'PIX')).isRight(),
        isTrue,
      );
      expect(remote.writes, ['FINISHED:PIX:Aceita']);
      expect(changed, [id]);
      expect((await local.getPendingRides()).single.id, other.id);
      expect(
        (await repo.finishRide(rideId: id, paymentMethod: 'PIX')).isLeft(),
        isTrue,
      );
      expect(remote.writes, hasLength(1));
    },
  );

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

class _Remote extends Fake implements IRideDataSource {
  final gate = Completer<void>();
  bool fail = true;
  final writes = <String>[];

  @override
  Future<void> createRideWithStatus({
    required DetectedRideDraftEntity ride,
    required String status,
    String? paymentMethod,
    String? cancelReason,
  }) async {
    await gate.future;
    if (fail) throw StateError('offline');
    writes.add('$status:$paymentMethod:${ride.passengerName}');
  }
}

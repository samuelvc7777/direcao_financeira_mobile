import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/accessibility_controller.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/core/network/api_error_mapper.dart';
import 'package:direcao_financeira_mobile/app/core/network/api_request_logger.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/i_ride_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/ride_local_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/repositories/ride_repository_impl.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/create_detected_ride_usecase.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/costs_gains_settings_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/google_api_config_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_costs_gains_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_google_api_config_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/services/resolved_google_api_key_service.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/costs_gains_settings_use_cases.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class _UnusedRemote extends Fake implements IRideDataSource {}

class _FakeCostsGainsRepository implements ICostsGainsRepository {
  _FakeCostsGainsRepository(this.settings);

  final CostsGainsSettingsEntity? settings;

  @override
  Future<Either<Failure, CostsGainsSettingsEntity?>>
  getCurrentUserSettings() async {
    return Right(settings);
  }

  @override
  Future<Either<Failure, bool>> hasCurrentUserSettings() async {
    return Right(settings != null);
  }

  @override
  Future<Either<Failure, CostsGainsSettingsEntity>> saveCurrentUserSettings(
    CostsGainsSettingsEntity entity,
  ) async {
    return Right(entity);
  }
}

class _FakeGoogleApiConfigRepository implements IGoogleApiConfigRepository {
  _FakeGoogleApiConfigRepository(this.config);

  final GoogleApiConfigEntity? config;

  @override
  Future<Either<Failure, GoogleApiConfigEntity?>> getConfig() async {
    return Right(config);
  }
}

void main() {
  const storageName = 'accessibility_controller_test';
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  const accessibilityChannel = MethodChannel(
    'com.direcao_financeira/accessibility',
  );

  late List<Map<String, dynamic>> nativeSettingsPayloads;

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
    Get.reset();
    await GetStorage(storageName).erase();
    nativeSettingsPayloads = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(accessibilityChannel, (call) async {
          if (call.method == 'updateSettings') {
            nativeSettingsPayloads.add(
              Map<String, dynamic>.from(call.arguments as Map),
            );
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(accessibilityChannel, null);
    await GetStorage(storageName).erase();
    Get.reset();
  });

  test('o canal ativa a pendência do print sem salvar outra corrida', () async {
    final storage = GetStorage(storageName);
    final local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    const mapper = ApiErrorMapper();
    Get.put(
      CreateDetectedRideUseCase(
        RideRepositoryImpl(
          _UnusedRemote(),
          localDataSource: local,
          apiErrorMapper: mapper,
          apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
        ),
      ),
    );
    final controller = AccessibilityController(storage: storage);
    controller.onInit();
    addTearDown(() {
      controller.onClose();
      accessibilityChannel.setMethodCallHandler(null);
    });
    Future<void> send(String method, Map<String, Object> data) async {
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final result = await messenger.handlePlatformMessage(
        accessibilityChannel.name,
        codec.encodeMethodCall(MethodCall(method, data)),
        null,
      );
      expect(codec.decodeEnvelope(result!), isTrue);
    }

    await send('onRaceDetected', {
      'platform_name': 'Uber',
      'from_photos': true,
      'valor_bruto': r'R$ 20,20',
      'km_total': 6.6,
      'minutos_total': 18,
      'origin_address': 'Rua Caetana Gatti',
      'destination_address': 'Tiradentes',
      'detected_at_epoch_ms': DateTime.now().millisecondsSinceEpoch,
      'offer_legs': {
        'pickup_km': 2.2,
        'pickup_minutes': 7,
        'trip_km': 4.4,
        'trip_minutes': 11,
      },
    });
    final id = (await local.getPendingRides()).single.id;
    await send('onPickupNavigation', {
      'platform': 'Uber',
      'photo': true,
      'minutes': 6,
      'km': 2.2,
    });
    expect(
      await controller.readerStatus(),
      contains(r'Corrida ativa: Uber · R$ 20,20'),
    );
    controller.resetPickupDetection();
    final pending = (await local.getPendingRides()).single;
    expect(pending.id, id);
    expect(pending.status, 'PENDING');
  });

  test('fluxo simultaneo preserva Uber 99 MoveSj, retorna ambiguidade e confirma selecao manual', () async {
    final storage = GetStorage(storageName);
    await storage.write('user', {'id': 42});
    final local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    const mapper = ApiErrorMapper();
    Get.put(
      CreateDetectedRideUseCase(
        RideRepositoryImpl(
          _UnusedRemote(),
          localDataSource: local,
          apiErrorMapper: mapper,
          apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
        ),
      ),
    );
    final removedCards = <Map<String, dynamic>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(accessibilityChannel, (call) async {
          if (call.method == 'removeOfferCard') {
            removedCards.add(Map<String, dynamic>.from(call.arguments as Map));
          }
          return true;
        });

    final controller = AccessibilityController(storage: storage);
    controller.onInit();
    addTearDown(() {
      controller.onClose();
      accessibilityChannel.setMethodCallHandler(null);
    });
    Future<Object?> invoke(String method, Map<String, Object> data) async {
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final result = await messenger.handlePlatformMessage(
        accessibilityChannel.name,
        codec.encodeMethodCall(MethodCall(method, data)),
        null,
      );
      return codec.decodeEnvelope(result!);
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    expect(
      await invoke('onRaceDetected', {
        'platform_name': 'Uber',
        'local_offer_id': 'live-uber-1',
        'valor_bruto': r'R$ 20,20',
        'km_total': 6.6,
        'minutos_total': 18,
        'origin_address': 'Rua A, 10',
        'destination_address': 'Rua B, 20',
        'detected_at_epoch_ms': nowMs - 400,
        'offer_legs': {
          'pickup_km': 2.2,
          'pickup_minutes': 6,
          'trip_km': 4.4,
          'trip_minutes': 12,
        },
      }),
      isTrue,
    );
    expect(
      await invoke('onRaceDetected', {
        'platform_name': 'Uber',
        'local_offer_id': 'live-uber-2',
        'valor_bruto': r'R$ 22,50',
        'km_total': 7.2,
        'minutos_total': 19,
        'origin_address': 'Rua C, 30',
        'destination_address': 'Rua D, 40',
        'detected_at_epoch_ms': nowMs - 300,
        'offer_legs': {
          'pickup_km': 2.2,
          'pickup_minutes': 6,
          'trip_km': 5.0,
          'trip_minutes': 13,
        },
      }),
      isTrue,
    );
    expect(
      await invoke('onRaceDetected', {
        'platform_name': '99',
        'local_offer_id': 'live-99-1',
        'valor_bruto': r'R$ 15,80',
        'km_total': 6.5,
        'minutos_total': 20,
        'origin_address': 'Rua E, 50',
        'destination_address': 'Rua F, 60',
        'detected_at_epoch_ms': nowMs - 200,
      }),
      isTrue,
    );
    expect(
      await invoke('onRaceDetected', {
        'platform_name': 'MoveSj',
        'local_offer_id': 'live-move-1',
        'valor_bruto': r'R$ 12,50',
        'km_total': 8.0,
        'minutos_total': 25,
        'passenger_name': 'Carlos',
        'origin_address': 'Av. G, 70',
        'destination_address': 'Rua H, 80',
        'detected_at_epoch_ms': nowMs - 100,
      }),
      isTrue,
    );

    final pending = await local.getPendingRides();
    expect(pending, hasLength(4));

    final ambiguous = await invoke('onPickupNavigation', {
      'platform': 'Uber',
      'photo': false,
      'minutes': 6,
      'km': 2.2,
    }) as Map;
    final candidates = ambiguous['ambiguousOffers'] as List;
    expect(candidates, hasLength(2));

    final chosenId = (candidates.first as Map)['id'] as int;
    final confirmed = await invoke('rideAction', {
      'action': 'confirmManualMatch',
      'id': chosenId,
      'photo': false,
    }) as Map;
    expect(confirmed['id'], chosenId);
    expect(removedCards, hasLength(1));
  });

  test(
    'syncSettingsWithNative nao zera custos quando use case ainda nao foi registrado',
    () async {
      final controller = AccessibilityController(
        storage: GetStorage(storageName),
      );

      await controller.syncSettingsWithNative();

      expect(nativeSettingsPayloads, hasLength(1));
      expect(nativeSettingsPayloads.single, isNot(contains('km_per_liter')));
      expect(
        nativeSettingsPayloads.single,
        isNot(contains('fuel_price_per_liter_cents')),
      );
    },
  );

  test('syncSettingsWithNative envia custos quando settings existem', () async {
    Get.put<GetCostsGainsSettingsUseCase>(
      GetCostsGainsSettingsUseCase(
        _FakeCostsGainsRepository(
          const CostsGainsSettingsEntity(
            userId: 1,
            desiredMonthlyProfitCents: 500000,
            workDaysPerWeek: 5,
            workHoursPerDay: 8,
            kmPerDay: 120,
            financeOrRentMonthlyCents: 0,
            insuranceMonthlyCents: 0,
            maintenanceMonthlyCents: 0,
            annualTaxesCents: 0,
            fuelPricePerLiterCents: 579,
            kmPerLiter: 10.5,
            platformFeeType: PlatformFeeType.percentage,
            platformFeeValue: 12,
          ),
        ),
      ),
    );
    final controller = AccessibilityController(
      storage: GetStorage(storageName),
    );

    await controller.syncSettingsWithNative();

    expect(nativeSettingsPayloads, hasLength(1));
    expect(nativeSettingsPayloads.single['fuel_price_per_liter_cents'], 579);
    expect(nativeSettingsPayloads.single['km_per_liter'], 10.5);
  });

  test('syncSettingsWithNative envia google_maps_api_key remota', () async {
    Get.put<ResolvedGoogleApiKeyService>(
      ResolvedGoogleApiKeyService(
        repository: _FakeGoogleApiConfigRepository(
          const GoogleApiConfigEntity(googleApiKey: ' remote-key '),
        ),
        fallbackGoogleMapsApiKey: 'fallback-key',
      ),
    );
    final controller = AccessibilityController(
      storage: GetStorage(storageName),
    );

    await controller.syncSettingsWithNative();

    expect(nativeSettingsPayloads, hasLength(1));
    expect(nativeSettingsPayloads.single['google_maps_api_key'], 'remote-key');
  });

  test(
    'syncSettingsWithNative envia fallback local quando remoto ausente',
    () async {
      Get.put<ResolvedGoogleApiKeyService>(
        ResolvedGoogleApiKeyService(
          repository: _FakeGoogleApiConfigRepository(
            const GoogleApiConfigEntity(googleApiKey: '   '),
          ),
          fallbackGoogleMapsApiKey: ' fallback-key ',
        ),
      );
      final controller = AccessibilityController(
        storage: GetStorage(storageName),
      );

      await controller.syncSettingsWithNative();

      expect(nativeSettingsPayloads, hasLength(1));
    expect(
      nativeSettingsPayloads.single['google_maps_api_key'],
      'fallback-key',
    );
  });

  test('duas chamadas concorrentes de onRaceDetected salvam apenas uma corrida', () async {
    final storage = GetStorage(storageName);
    final local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    const mapper = ApiErrorMapper();
    Get.put(
      CreateDetectedRideUseCase(
        RideRepositoryImpl(
          _UnusedRemote(),
          localDataSource: local,
          apiErrorMapper: mapper,
          apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
        ),
      ),
    );
    final controller = AccessibilityController(storage: storage);
    controller.onInit();
    addTearDown(() {
      controller.onClose();
      accessibilityChannel.setMethodCallHandler(null);
    });
    Future<Object?> invoke(Map<String, Object> data) async {
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final result = await messenger.handlePlatformMessage(
        accessibilityChannel.name,
        codec.encodeMethodCall(MethodCall('onRaceDetected', data)),
        null,
      );
      return codec.decodeEnvelope(result!);
    }

    final payload = <String, Object>{
      'platform_name': 'Uber',
      'local_offer_id': 'live-uber-race-1',
      'valor_bruto': r'R$ 20,20',
      'km_total': 6.6,
      'minutos_total': 18,
      'origin_address': 'Rua Caetana Gatti, Colônia do Marçal',
      'destination_address': 'Avenida Presidente Castelo Branco',
      'detected_at_epoch_ms': DateTime.now().millisecondsSinceEpoch,
    };
    await Future.wait([invoke(payload), invoke(payload)]);

    final pending = await local.getPendingRides();
    expect(pending, hasLength(1));
  });

  test('valor com ponto decimal e interpretado em centavos corretamente', () async {
    final storage = GetStorage(storageName);
    final local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    const mapper = ApiErrorMapper();
    Get.put(
      CreateDetectedRideUseCase(
        RideRepositoryImpl(
          _UnusedRemote(),
          localDataSource: local,
          apiErrorMapper: mapper,
          apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
        ),
      ),
    );
    final controller = AccessibilityController(storage: storage);
    controller.onInit();
    addTearDown(() {
      controller.onClose();
      accessibilityChannel.setMethodCallHandler(null);
    });
    const codec = StandardMethodCodec();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    await messenger.handlePlatformMessage(
      accessibilityChannel.name,
      codec.encodeMethodCall(
        MethodCall('onRaceDetected', {
          'platform_name': '99',
          'local_offer_id': 'live-99-dot-price',
          'valor_bruto': r'R$ 15.80',
          'km_total': 6.5,
          'minutos_total': 16,
          'origin_address': 'Rua da Prata, 100 - Centro',
          'destination_address': 'Av. Leite de Castro, 50 - Fabricas',
          'detected_at_epoch_ms': DateTime.now().millisecondsSinceEpoch,
        }),
      ),
      null,
    );

    final pending = await local.getPendingRides();
    expect(pending.single.grossValueCents, 1580);
  });

  test('enriquecimento com mesmo local_offer_id atualiza corrida pendente sem duplicar', () async {
    final storage = GetStorage(storageName);
    final local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    const mapper = ApiErrorMapper();
    Get.put(
      CreateDetectedRideUseCase(
        RideRepositoryImpl(
          _UnusedRemote(),
          localDataSource: local,
          apiErrorMapper: mapper,
          apiRequestLogger: ApiRequestLogger(apiErrorMapper: mapper),
        ),
      ),
    );
    final controller = AccessibilityController(storage: storage);
    controller.onInit();
    addTearDown(() {
      controller.onClose();
      accessibilityChannel.setMethodCallHandler(null);
    });
    Future<Object?> invoke(Map<String, Object> data) async {
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final result = await messenger.handlePlatformMessage(
        accessibilityChannel.name,
        codec.encodeMethodCall(MethodCall('onRaceDetected', data)),
        null,
      );
      return codec.decodeEnvelope(result!);
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    expect(
      await invoke({
        'platform_name': '99',
        'local_offer_id': 'live-99-enrich-1',
        'valor_bruto': r'R$ 15,80',
        'km_total': 0.2,
        'minutos_total': 3,
        'origin_address': 'Rua da Prata, 100 - Centro',
        'destination_address': '',
        'detected_at_epoch_ms': nowMs,
      }),
      isTrue,
    );
    expect(
      await invoke({
        'platform_name': '99',
        'local_offer_id': 'live-99-enrich-1',
        'is_enrichment': true,
        'valor_bruto': r'R$ 15,80',
        'km_total': 5.8,
        'minutos_total': 18,
        'origin_address': 'Rua da Prata, 100 - Centro',
        'destination_address': 'Av. Leite de Castro, 50 - Fabricas',
        'detected_at_epoch_ms': nowMs + 500,
      }),
      isTrue,
    );

    final pending = await local.getPendingRides();
    expect(pending, hasLength(1));
    expect(pending.single.totalKm, closeTo(5.8, 0.001));
    expect(pending.single.destination, 'Av. Leite de Castro, 50 - Fabricas');
  });
}

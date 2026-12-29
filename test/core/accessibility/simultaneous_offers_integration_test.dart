import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/active_ride.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/pickup_tracker.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/recent_offer_cache.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/ride_local_datasource.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/transaction_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_transaction_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/ride_status_use_cases.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class _Entry extends Fake implements TransactionEntity {
  _Entry(this.description, this.amountCents, this.bankAccountId, this.categoryId);
  @override
  final String description;
  @override
  final int amountCents;
  @override
  final int? bankAccountId;
  @override
  final int categoryId;
  @override
  TransactionType get type => TransactionType.income;
  @override
  TransactionStatus get status => TransactionStatus.cleared;
}

class _Ledger extends Fake implements ITransactionRepository {
  final created = <_Entry>[];
  bool failNextGet = false;
  bool failNextCreateAfterCommit = false;
  @override
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    required DateTime referenceMonth,
  }) async {
    if (failNextGet) {
      failNextGet = false;
      return Left(NetworkFailure('offline'));
    }
    return Right(List<TransactionEntity>.from(created));
  }

  @override
  Future<Either<Failure, TransactionEntity>> createTransaction({
    required TransactionType type,
    TransactionStatus status = TransactionStatus.cleared,
    required AssetType assetType,
    required int amountCents,
    required int categoryId,
    required String description,
    required DateTime transactionDate,
    int? bankAccountId,
    int? creditCardId,
    int? installmentCount,
    int? recurrenceCount,
  }) async {
    final entry = _Entry(description, amountCents, bankAccountId, categoryId);
    created.add(entry);
    if (failNextCreateAfterCommit) {
      failNextCreateAfterCommit = false;
      return Left(NetworkFailure('timeout_after_commit'));
    }
    return Right(entry);
  }
}

class _Finish extends Fake implements FinishRideUseCase {
  int failRemaining = 0;
  final finishedIds = <int>[];
  @override
  Future<Either<Failure, Unit>> call({
    required int rideId,
    required String paymentMethod,
  }) async {
    if (failRemaining > 0) {
      failRemaining--;
      return Left(NetworkFailure('offline'));
    }
    finishedIds.add(rideId);
    await Get.find<IRideLocalDataSource>().removePendingRide(rideId);
    return const Right(unit);
  }
}

void main() {
  const storageName = 'simultaneous_offers_integration_test';
  late GetStorage storage;
  late IRideLocalDataSource local;
  late _Ledger ledger;
  late _Finish finish;
  late RecentOfferCache cache;
  late PickupTracker tracker;
  late ActiveRideManager manager;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    await GetStorage.init(storageName);
  });

  setUp(() async {
    Get.reset();
    storage = GetStorage(storageName);
    await storage.erase();
    await storage.write('user', {'id': 7});
    local = Get.put<IRideLocalDataSource>(RideLocalDataSourceImpl(storage: storage));
    ledger = _Ledger();
    finish = _Finish();
    Get.put<ITransactionRepository>(ledger);
    Get.put<FinishRideUseCase>(finish);
    cache = RecentOfferCache();
    tracker = PickupTracker(
      cache,
      isPending: (offer) async => (await local.getPendingRideById(offer.id))?.status == 'PENDING',
    );
    manager = ActiveRideManager(storage, () {}, () {});
  });

  tearDown(() {
    tracker.reset();
  });

  Future<RecentOffer> saveOffer({
    required String platform,
    required int cents,
    required String origin,
    required String destination,
    double pickupKm = 2.0,
    int pickupMin = 6,
    double tripKm = 4.4,
    int tripMin = 12,
    bool fromPhotos = false,
  }) async {
    final now = DateTime.now();
    final draft = DetectedRideDraftEntity(
      platformName: platform,
      detectedAt: now,
      paymentMethod: 'APP',
      grossValueCents: cents,
      netProfitCents: 0,
      totalKm: pickupKm + tripKm,
      totalTimeSeconds: (pickupMin + tripMin) * 60,
      gainPerKmCents: ((cents) / (pickupKm + tripKm)).round(),
      gainPerHourCents: ((cents * 60) / (pickupMin + tripMin)).round(),
      originAddress: origin,
      destinationAddress: destination,
    );
    final saved = await local.savePendingRide(draft);
    cache.remember(
      saved.id,
      draft,
      {
        'pickup_km': pickupKm,
        'pickup_minutes': pickupMin,
        'trip_km': tripKm,
        'trip_minutes': tripMin,
      },
      fromPhotos: fromPhotos,
    );
    return (fromPhotos ? cache.recentBySource(platform, fromPhotos: true) : cache.recent(platform))
        .firstWhere((o) => o.id == saved.id);
  }

  test('Uber ativa recebe oferta 99, aceita como proxima, finaliza atual e promove proxima sem perder enderecos', () async {
    final uber = await saveOffer(
      platform: 'Uber',
      cents: 2020,
      origin: 'Rua Caetana Gatti, 10 - Colonia',
      destination: 'Av. Tiradentes, 50 - Centro',
    );
    final n99 = await saveOffer(
      platform: '99',
      cents: 1850,
      origin: 'Rua Santo Antonio, 200 - Centro',
      destination: 'Rua Sao Jose, 300 - Tejuco',
      pickupKm: 1.5,
      pickupMin: 4,
    );

    final accepted = await manager.handle({'action': 'accept'}, offer: uber);
    expect(accepted['id'], uber.id);
    expect(accepted['origin'], 'Rua Caetana Gatti, 10 - Colonia');
    await manager.handle({'action': 'pickup', 'id': uber.id});
    await manager.handle({'action': 'start', 'id': uber.id});

    // Oferta da MoveSJ chegando nao altera a Uber ativa nem a proxima!
    await saveOffer(
      platform: 'MoveSj',
      cents: 1250,
      origin: 'Rua Move, 1',
      destination: 'Rua Dest Move, 2',
    );
    var restored = await manager.handle({'action': 'restore'});
    expect(restored['id'], uber.id);
    expect(restored['origin'], 'Rua Caetana Gatti, 10 - Colonia');
    expect(restored['destination'], 'Av. Tiradentes, 50 - Centro');

    // PickupTracker agora permite identificar proxima corrida mesmo com ativa em andamento
    final match = await tracker.observeWithResult(
      {'platform': '99', 'photo': false, 'minutes': 4, 'km': 1.5},
      excludeRideIds: {uber.id},
    );
    expect(match.isMatched, isTrue);
    expect(match.offer?.id, n99.id);

    final withNext = await manager.handle({'action': 'accept'}, offer: n99);
    expect(withNext['id'], uber.id);
    expect(withNext['phase'], 'IN_PROGRESS');
    expect((withNext['nextRide'] as Map)['id'], n99.id);
    expect((withNext['nextRide'] as Map)['phase'], 'ACCEPTED');

    // Reinicializacao preserva corrida ativa e proxima corrida
    final restarted = ActiveRideManager(storage, () {}, () {});
    restored = await restarted.handle({'action': 'restore'});
    expect(restored['id'], uber.id);
    expect((restored['nextRide'] as Map)['id'], n99.id);

    // Finaliza atual -> lanca apenas 1 entrada e promove proxima na etapa de embarque
    await restarted.handle({'action': 'end', 'id': uber.id});
    final done = await restarted.handle({
      'action': 'confirm',
      'id': uber.id,
      'amount': 2020,
      'method': 'PIX',
      'account': 1,
      'category': 2,
    });
    expect(done['id'], n99.id);
    expect(done['phase'], 'ACCEPTED');
    expect(done['origin'], 'Rua Santo Antonio, 200 - Centro');
    expect(done['nextRide'], isNull);
    expect(ledger.created, hasLength(1));
  });

  test('cancelamento da proxima corrida devolve para PENDING sem afetar corrida ativa ou financeiro', () async {
    final uber = await saveOffer(platform: 'Uber', cents: 2020, origin: 'A', destination: 'B');
    final n99 = await saveOffer(platform: '99', cents: 1580, origin: 'C', destination: 'D');
    await manager.handle({'action': 'accept'}, offer: uber);
    await manager.handle({'action': 'accept'}, offer: n99);

    final res = await manager.handle({'action': 'cancelNext', 'id': n99.id});
    expect(res['id'], uber.id);
    expect(res['nextRide'], isNull);
    expect((await local.getPendingRideById(n99.id))?.status, 'PENDING');
    expect(ledger.created, isEmpty);
  });

  test('associacao ambigua retorna candidatas sem escolher automaticamente', () async {
    await saveOffer(platform: 'Uber', cents: 2000, origin: 'Rua A, 10', destination: 'Rua B, 20', pickupKm: 2.0, pickupMin: 6);
    await saveOffer(platform: 'Uber', cents: 2100, origin: 'Rua C, 30', destination: 'Rua D, 40', pickupKm: 2.0, pickupMin: 6);
    final match = await tracker.observeWithResult({'platform': 'Uber', 'photo': false, 'minutes': 6, 'km': 2.0});
    expect(match.isAmbiguous, isTrue);
    expect(match.candidates, hasLength(2));
    expect(tracker.active, isNull);
  });

  test('duplo toque, falha de rede e recuperacao parcial mantem idempotencia financeira persistente', () async {
    final uber = await saveOffer(platform: 'Uber', cents: 2020, origin: 'Rua A', destination: 'Rua B');
    await manager.handle({'action': 'accept'}, offer: uber);
    await manager.handle({'action': 'start', 'id': uber.id});
    await manager.handle({'action': 'end', 'id': uber.id});

    // Duplo toque simultaneo
    final f1 = manager.handle({
      'action': 'confirm',
      'id': uber.id,
      'amount': 2020,
      'method': 'PIX',
      'account': 1,
      'category': 2,
    });
    final f2 = manager.handle({
      'action': 'confirm',
      'id': uber.id,
      'amount': 2020,
      'method': 'PIX',
      'account': 1,
      'category': 2,
    });
    finish.failRemaining = 1;
    final results = await Future.wait([f1, f2]);
    expect(results.any((r) => r['error'] != null), isTrue);
    expect(ledger.created, hasLength(1));

    // Retry apos reinicializacao: recupera sem duplicar entrada
    final restarted = ActiveRideManager(storage, () {}, () {});
    final retried = await restarted.handle({'action': 'confirm', 'id': uber.id});
    expect(retried['message'], isNotNull);
    expect(ledger.created, hasLength(1));
    expect(await local.getPendingRideById(uber.id), isNull);
  });

  test('reconcilia entrada existente na virada de mes local/UTC sem duplicar', () async {
    final uber = await saveOffer(platform: 'Uber', cents: 3000, origin: 'Rua X', destination: 'Rua Y');
    await manager.handle({'action': 'accept'}, offer: uber);
    await manager.handle({'action': 'start', 'id': uber.id});
    await manager.handle({'action': 'end', 'id': uber.id});

    // Simula entrada ja commitada no servidor apos timeout anterior, com endedAt no limite do mes.
    final activeData = Map<String, dynamic>.from(storage.read('active_ride_7') as Map);
    activeData['endedAt'] = DateTime(2026, 12, 31, 23, 30).toIso8601String();
    await storage.write('active_ride_7', activeData);
    ledger.created.add(_Entry('Corrida Uber #${-uber.id}', 3000, 1, 2));

    final result = await manager.handle({
      'action': 'confirm',
      'id': uber.id,
      'amount': 3000,
      'method': 'PIX',
      'account': 1,
      'category': 2,
    });
    expect(result['message'], isNotNull);
    expect(ledger.created, hasLength(1));
    expect(await local.getPendingRideById(uber.id), isNull);
  });

  test('simulacao pelo Google Fotos fica isolada e nunca substitui corrida real ativa', () async {
    final real = await saveOffer(platform: 'Uber', cents: 2500, origin: 'Real A', destination: 'Real B');
    final photo = await saveOffer(
      platform: 'Uber',
      cents: 2020,
      origin: 'Foto A',
      destination: 'Foto B',
      fromPhotos: true,
    );

    await manager.handle({'action': 'accept'}, offer: real);
    final simRes = await manager.handle({'action': 'accept'}, offer: photo);
    expect(simRes['photo'], isTrue);

    final restoredReal = await manager.handle({'action': 'restore'});
    expect(restoredReal['id'], real.id);
    expect(restoredReal['photo'], isFalse);

    await manager.handle({'action': 'start', 'id': photo.id, 'photo': true});
    await manager.handle({'action': 'end', 'id': photo.id, 'photo': true});
    await manager.handle({'action': 'confirm', 'id': photo.id, 'photo': true});
    expect(ledger.created, isEmpty);
    expect((await local.getPendingRideById(photo.id))?.status, 'PENDING');
    expect((await local.getPendingRideById(real.id))?.status, 'ACCEPTED');
  });
}

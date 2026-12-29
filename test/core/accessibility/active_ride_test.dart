import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/accessibility/active_ride.dart';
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

class _Entry extends Fake implements TransactionEntity {}

class _Ledger extends Fake implements ITransactionRepository {
  final amounts = <int>[];
  @override
  Future<Either<Failure, List<TransactionEntity>>> getTransactions({
    required DateTime referenceMonth,
  }) async => const Right([]);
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
    amounts.add(amountCents);
    return Right(_Entry());
  }
}

class _Finish extends Fake implements FinishRideUseCase {
  int calls = 0;
  @override
  Future<Either<Failure, Unit>> call({
    required int rideId,
    required String paymentMethod,
  }) async {
    if (++calls == 1) return Left(NetworkFailure('offline'));
    await Get.find<IRideLocalDataSource>().removePendingRide(rideId);
    return const Right(unit);
  }
}

void main() {
  const name = 'active_ride_test';
  late GetStorage storage;
  late IRideLocalDataSource local;
  late _Ledger ledger;
  late int id;
  ActiveRide create() => ActiveRide(storage, () {}, () {});
  RecentOffer offer(bool photo) => RecentOffer(
    id: id,
    platform: 'Uber',
    detectedAt: DateTime.now(),
    valueCents: 2020,
    origin: null,
    destination: null,
    pickup: null,
    trip: null,
    fromPhotos: photo,
  );
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    await GetStorage.init(name);
  });
  setUp(() async {
    Get.reset();
    storage = GetStorage(name);
    await storage.erase();
    await storage.write('user', {'id': 42});
    local = Get.put<IRideLocalDataSource>(
      RideLocalDataSourceImpl(storage: storage),
    );
    ledger = _Ledger();
    Get.put<ITransactionRepository>(ledger);
    Get.put<FinishRideUseCase>(_Finish());
    id = (await local.savePendingRide(
      const DetectedRideDraftEntity(
        platformName: 'Uber',
        paymentMethod: 'APP',
        grossValueCents: 2020,
        netProfitCents: 0,
        totalKm: 6.6,
        totalTimeSeconds: 1080,
        gainPerKmCents: 306,
        gainPerHourCents: 6733,
      ),
    )).id;
  });
  test(
    'aceita, inicia, confirma outro valor e repete só a finalização após falha',
    () async {
      final flow = create();
      await flow.handle({'action': 'accept'}, offer: offer(false));
      expect((await local.getPendingRideById(id))!.status, 'ACCEPTED');
      await flow.handle({'action': 'start', 'id': id});
      expect(
        (await create().handle({'action': 'restore'}))['phase'],
        'IN_PROGRESS',
      );
      await flow.handle({'action': 'end', 'id': id});
      expect(ledger.amounts, isEmpty);
      final result = await flow.handle({
        'action': 'confirm',
        'id': id,
        'amount': 2150,
        'category': 1,
        'account': 2,
        'method': 'PIX',
      });
      expect(result['error'], isNotNull);
      expect((await local.getPendingRideById(id))!.grossValueCents, 2150);
      expect(
        (await create().handle({'action': 'confirm', 'id': id}))['message'],
        isNotNull,
      );
      expect(ledger.amounts, [2150]);
      expect(await local.getPendingRideById(id), isNull);
    },
  );
  test('embarque persiste, sem iniciar a viagem até iniciar destino', () async {
    final flow = create();
    final accepted = await flow.handle({
      'action': 'accept',
    }, offer: offer(false));
    expect(accepted['pickupStarted'], false);
    await flow.handle({'action': 'pickup', 'id': id});
    final pickup = await create().handle({'action': 'restore'});
    expect(pickup['pickupStarted'], true);
    expect((await local.getPendingRideById(id))!.status, 'ACCEPTED');
    final trip = await flow.handle({'action': 'start', 'id': id});
    expect(trip['phase'], 'IN_PROGRESS');
    expect(trip['pickupStarted'], false);
    expect(ledger.amounts, isEmpty);
  });
  test('Google Fotos não altera a pendência e nunca lança receita', () async {
    final flow = create();
    await flow.handle({'action': 'accept'}, offer: offer(true));
    for (final action in ['pickup', 'start', 'end', 'confirm']) {
      await flow.handle({'action': action, 'id': id});
    }
    expect(ledger.amounts, isEmpty);
    expect((await local.getPendingRideById(id))!.status, 'PENDING');
  });
  test('recusa valor inválido, outra corrida e outro usuário', () async {
    final flow = create();
    await flow.handle({'action': 'accept'}, offer: offer(false));
    await flow.handle({'action': 'end', 'id': id + 1});
    expect((await local.getPendingRideById(id))!.status, 'ACCEPTED');
    await flow.handle({'action': 'end', 'id': id});
    await flow.handle({
      'action': 'confirm',
      'id': id,
      'amount': 0,
      'category': 1,
      'account': 2,
      'method': 'PIX',
    });
    await storage.write('user', {'id': 55});
    expect(await flow.handle({'action': 'restore'}), isEmpty);
    expect(ledger.amounts, isEmpty);
  });
}

import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/detected_ride_draft_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/paged_result_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/ride_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/ride_import_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_ride_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/create_detected_ride_usecase.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/get_rides_usecase.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/journey/import_ride_photo_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/journey/import_ride_photo_view.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/journey/widgets/ride_details_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('exibe as medidas e a ação de salvar em uma tela compacta', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _FakeRideRepository();
    Get.put(
      ImportRidePhotoController(
        createFinishedRideUseCase: CreateFinishedRideUseCase(repository),
        updateFinishedRideUseCase: UpdateFinishedRideUseCase(repository),
        getRidesUseCase: GetRidesUseCase(repository),
      ),
    );

    await tester.pumpWidget(const GetMaterialApp(home: ImportRidePhotoView()));
    await tester.pumpAndSettle();

    expect(find.text('Escolher na galeria'), findsOneWidget);
    expect(find.text('Medidas da corrida'), findsOneWidget);
    expect(find.text('SALVAR CORRIDA'), findsOneWidget);

    final pageScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Uber').hitTestable(),
      160,
      scrollable: pageScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uber'));
    await tester.pumpAndSettle();
    final controller = Get.find<ImportRidePhotoController>();
    expect(controller.selectedPlatform.value, 'Uber');

    await tester.scrollUntilVisible(
      find.text('Voucher').hitTestable(),
      160,
      scrollable: pageScroll,
    );
    await tester.pumpAndSettle();
    final card = tester.getCenter(find.text('Cartão'));
    final cash = tester.getCenter(find.text('Dinheiro'));
    final pix = tester.getCenter(find.text('Pix'));
    final voucher = tester.getCenter(find.text('Voucher'));
    expect(card.dy, cash.dy);
    expect(pix.dy, voucher.dy);
    expect(card.dy, lessThan(pix.dy));
    expect(card.dx, lessThan(cash.dx));
    expect(pix.dx, lessThan(voucher.dx));

    await tester.tap(find.text('Voucher'));
    await tester.pumpAndSettle();
    expect(controller.selectedPaymentOption.value, RidePaymentOption.voucher);
    expect(tester.takeException(), isNull);
  });

  testWidgets('salva corrida sem endereços, com as medidas conferidas', (
    tester,
  ) async {
    final repository = _FakeRideRepository();
    final controller = ImportRidePhotoController(
      createFinishedRideUseCase: CreateFinishedRideUseCase(repository),
      updateFinishedRideUseCase: UpdateFinishedRideUseCase(repository),
      getRidesUseCase: GetRidesUseCase(repository),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(name: '/', page: () => const SizedBox.shrink()),
          GetPage(name: '/import', page: () => const SizedBox.shrink()),
        ],
      ),
    );
    Get.toNamed('/import');
    await tester.pumpAndSettle();

    controller.parsedDateTime.value = DateTime(2026, 5, 12, 19);
    controller.amountController.text = 'R\$ 17,51';
    controller.passengerController.text = 'Carolina';
    controller.passengerRatingController.text = '5,0';
    controller.distanceKmController.text = '8,5';
    controller.durationMinutesController.text = '19';
    controller.selectedPaymentOption.value = RidePaymentOption.pix;

    await controller.saveRide();
    await tester.pumpAndSettle();

    expect(repository.lastFinishedRide?.detectedAt, DateTime(2026, 5, 12, 19));
    expect(repository.lastFinishedRide?.originAddress, isNull);
    expect(repository.lastFinishedRide?.destinationAddress, isNull);
    expect(repository.lastFinishedRide?.paymentMethod, 'PIX');
    expect(repository.lastFinishedRide?.passengerRating, 5.0);
    expect(repository.lastFinishedRide?.totalKm, 8.5);
    expect(repository.lastFinishedRide?.totalTimeSeconds, 19 * 60);
    expect(repository.lastFinishedRide?.gainPerKmCents, 206);
    expect(repository.lastFinishedRide?.gainPerHourCents, 5529);
    expect(Get.currentRoute, '/');

    controller.onClose();
  });

  testWidgets('atualiza corrida selecionada ao salvar dados importados', (
    tester,
  ) async {
    final repository = _FakeRideRepository();
    final controller = ImportRidePhotoController(
      createFinishedRideUseCase: CreateFinishedRideUseCase(repository),
      updateFinishedRideUseCase: UpdateFinishedRideUseCase(repository),
      getRidesUseCase: GetRidesUseCase(repository),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(name: '/', page: () => const SizedBox.shrink()),
          GetPage(name: '/import', page: () => const SizedBox.shrink()),
        ],
      ),
    );
    Get.toNamed('/import');
    await tester.pumpAndSettle();

    controller.selectRide(
      RideEntity(
        id: 42,
        status: 'FINISHED',
        appName: 'MoveSJ',
        paymentMethod: 'PIX',
        createdAt: DateTime(2026, 5, 11, 18),
        grossValueCents: 1000,
        date: '11/05',
        time: '18:00',
        origin: 'Origem antiga',
        destination: 'Destino antigo',
        passenger: 'Cliente antigo',
        totalKm: 4,
        totalTimeSeconds: 12 * 60,
        durationMinutes: 12,
        gainPerKmCents: 250,
        gainPerHourCents: 5000,
      ),
    );
    controller.parsedDateTime.value = DateTime(2026, 5, 12, 20);
    controller.amountController.text = 'R\$ 25,00';
    controller.passengerController.text = 'Cliente novo';
    controller.distanceKmController.text = '10';
    controller.durationMinutesController.text = '25';
    controller.pickupDistanceKmController.text = '0';
    controller.pickupDurationMinutesController.text = '0';
    controller.selectedPaymentOption.value = RidePaymentOption.pix;

    await controller.saveRide();
    await tester.pumpAndSettle();

    expect(repository.lastFinishedRide, isNull);
    expect(repository.lastUpdatedRideId, 42);
    expect(repository.lastUpdatedRide?.detectedAt, DateTime(2026, 5, 12, 20));
    expect(repository.lastUpdatedRide?.grossValueCents, 2500);
    expect(repository.lastUpdatedRide?.originAddress, 'Origem antiga');
    expect(Get.currentRoute, '/');

    controller.onClose();
  });
}

class _FakeRideRepository implements IRideRepository {
  @override
  Future<Either<Failure, Unit>> updateRideDetails({
    required RideEntity ride,
  }) async => throw UnimplementedError();

  DetectedRideDraftEntity? lastFinishedRide;
  DetectedRideDraftEntity? lastUpdatedRide;
  int? lastUpdatedRideId;

  @override
  Future<Either<Failure, Unit>> createDetectedRide(
    DetectedRideDraftEntity ride,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> createFinishedRide(
    DetectedRideDraftEntity ride,
  ) async {
    lastFinishedRide = ride;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> updateFinishedRide({
    required int rideId,
    required DetectedRideDraftEntity ride,
  }) async {
    lastUpdatedRideId = rideId;
    lastUpdatedRide = ride;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> cancelRide({
    required int rideId,
    required String cancelReason,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> deleteRide({required int rideId}) async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> finishRide({
    required int rideId,
    required String paymentMethod,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, PagedResultEntity<RideImportEntity>>>
  getImportableRides({
    String period = 'month',
    String? date,
    String? endDate,
    String? status = 'FINISHED',
    int offset = 0,
    int limit = 100,
  }) async => Right(
    PagedResultEntity(
      items: const [],
      totalCount: 0,
      offset: offset,
      limit: limit,
    ),
  );

  @override
  Future<Either<Failure, PagedResultEntity<RideEntity>>> getRides({
    String period = 'day',
    String? date,
    String? endDate,
    String? status,
    int offset = 0,
    int limit = 20,
  }) async => Right(
    PagedResultEntity(
      items: const [],
      totalCount: 0,
      offset: offset,
      limit: limit,
    ),
  );
}

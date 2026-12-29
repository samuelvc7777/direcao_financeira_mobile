import 'dart:async';

import 'package:direcao_financeira_mobile/app/core/app_bubble/app_bubble_service.dart';
import 'package:dartz/dartz.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/core/preferences/app_preferences.dart';
import 'package:direcao_financeira_mobile/app/core/session/user_cache.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/fuel_measurement.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/subscription_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/user_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/i_auth_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/repositories/fuel_measurement_repository.dart';
import 'package:direcao_financeira_mobile/app/domain/services/premium_access_policy.dart';
import 'package:direcao_financeira_mobile/app/domain/usecases/auth_session_use_cases.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/settings/settings_controller.dart';
import 'package:direcao_financeira_mobile/app/presentation/modules/settings/settings_view.dart';
import 'package:direcao_financeira_mobile/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _FakeAuthRepository implements IAuthRepository {
  bool logoutCalled = false;
  UserEntity? storedUser;
  String? updatedProfilePhotoBase64;

  @override
  Either<Failure, UserEntity?> getStoredUser() => Right(storedUser);

  @override
  Future<Either<Failure, String?>> getToken() async => const Right(null);

  @override
  Future<Either<Failure, UserEntity>> login(String email, String password) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> logout() async {
    logoutCalled = true;
    return const Right(null);
  }

  @override
  Future<Either<Failure, UserEntity>> register(
    String name,
    String email,
    String password,
    String phone, {
    String? referralCode,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> sendPasswordResetEmail(String email) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> updatePassword(String password) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, UserEntity>> updateProfilePhotoBase64(
    String? profilePhotoBase64,
  ) {
    updatedProfilePhotoBase64 = profilePhotoBase64;
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> saveToken(String token) {
    throw UnimplementedError();
  }

  @override
  Future<Either<Failure, void>> saveUser(UserEntity user) {
    throw UnimplementedError();
  }
}

class _FakePreferences implements AppPreferences {
  _FakePreferences({this.initialValue});

  final bool? initialValue;

  @override
  bool? readBool(String key) => initialValue;

  @override
  int? readInt(String key) => null;

  @override
  double? readDouble(String key) => null;

  @override
  String? readString(String key) => null;

  @override
  Future<void> writeBool(String key, bool value) async {}

  @override
  Future<void> writeInt(String key, int value) async {}

  @override
  Future<void> writeDouble(String key, double value) async {}

  @override
  Future<void> writeString(String key, String value) async {}
}

class _FakeAppBubbleService implements AppBubbleService {
  @override
  Future<bool> isBubbleRunning() async => false;

  @override
  Future<bool> isOverlayPermissionGranted() async => true;

  @override
  Future<void> openOverlayPermissionSettings() async {}

  @override
  Future<void> startBubble() async {}

  @override
  Future<void> stopBubble() async {}
}

class _ReadOnlyUserCache extends Fake implements UserCache {
  @override
  UserEntity getUser() => UserEntity(
    id: 1,
    email: 'motorista@example.com',
    name: 'Motorista',
    role: 'user',
    isActive: true,
    activeSubscription: SubscriptionEntity(
      id: 1,
      status: 'ACTIVE',
      endDate: DateTime.now().add(const Duration(days: 30)),
      autoRenew: true,
    ),
  );
}

class _FakeFuelMeasurements implements FuelMeasurementRepository {
  final accounts = <String, List<FuelMeasurement>>{};
  final changes = StreamController<String?>.broadcast();
  bool loseNextSaveResponse = false;

  @override
  String? accountId = 'account-a';

  @override
  Stream<String?> get accountChanges => changes.stream;

  void switchAccount(String id) {
    accountId = id;
    changes.add(id);
  }

  @override
  Future<void> save({
    required String accountId,
    required String measurementId,
    required FuelMeasurementMethod method,
    required String distanceKm,
    required String liters,
  }) async {
    expect(accountId, this.accountId);
    final records = accounts.putIfAbsent(accountId, () => []);
    if (records.any((record) => record.id == measurementId)) return;
    records.insert(
      0,
      FuelMeasurement(
        id: measurementId,
        createdAt: DateTime(2026, 12, 5, 12, records.length),
        method: method,
        distanceKm: distanceKm,
        liters: liters,
        kmPerLiter: double.parse(distanceKm) / double.parse(liters),
      ),
    );
    if (loseNextSaveResponse) {
      loseNextSaveResponse = false;
      throw StateError('A resposta do servidor não chegou.');
    }
  }

  @override
  Future<List<FuelMeasurement>> history(String accountId) async {
    expect(accountId, this.accountId);
    return List.of(accounts[accountId] ?? []);
  }
}

Future<void> _openFuelConsumption(
  WidgetTester tester, {
  FuelMeasurementRepository? measurements,
}) async {
  final repository = _FakeAuthRepository();
  Get.put<UserCache>(_ReadOnlyUserCache());
  Get.put(const PremiumAccessPolicy());
  if (measurements != null) Get.put<FuelMeasurementRepository>(measurements);
  Get.put(
    SettingsController(
      appBubbleService: _FakeAppBubbleService(),
      preferences: _FakePreferences(),
      getStoredUserUseCase: GetStoredUserUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      updateProfilePhotoUseCase: UpdateProfilePhotoUseCase(repository),
    ),
  );
  await tester.pumpWidget(
    GetMaterialApp(home: const SettingsView(), getPages: AppPages.pages),
  );
  await tester.pumpAndSettle();

  final entry = find.text('Consumo de combustível');
  expect(entry, findsOneWidget);
  await tester.ensureVisible(entry);
  await tester.tap(entry);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(Get.reset);

  testWidgets('renderiza secoes principais, card de perfil e sair da conta', (
    tester,
  ) async {
    final repository = _FakeAuthRepository()
      ..storedUser = UserEntity(
        id: 1,
        email: 'samuel@example.com',
        name: 'Samuel Vitor',
        role: 'user',
        isActive: true,
      );

    final preferences = _FakePreferences(initialValue: true);
    final appBubbleService = _FakeAppBubbleService();
    final controller = SettingsController(
      appBubbleService: appBubbleService,
      preferences: preferences,
      getStoredUserUseCase: GetStoredUserUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      updateProfilePhotoUseCase: UpdateProfilePhotoUseCase(repository),
    )..onInit();
    Get.put<SettingsController>(controller);

    await tester.pumpWidget(
      GetMaterialApp(theme: ThemeData.dark(), home: const SettingsView()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Ajustes'),
      findsOneWidget,
    ); // O CustomAppBar tem apenas 1 titulo 'Ajustes' renderizado visivelmente.
    expect(find.text('Sem plano ativo'), findsOneWidget);
    expect(find.text('Video demonstrativo'), findsOneWidget);
    expect(find.text('FINANCAS'), findsOneWidget);
    expect(find.text('CATEGORIAS'), findsOneWidget);
    expect(find.text('CONFIGURACOES DE TRABALHO (SEMAFORO)'), findsOneWidget);
    expect(find.text('Configurar gravação'), findsOneWidget);
    expect(find.text('JORNADA E METAS'), findsOneWidget);
    expect(find.text('Sair da conta'), findsOneWidget);
  });

  testWidgets('cta Ver plano navega para rota de assinatura', (tester) async {
    final repository = _FakeAuthRepository();
    final preferences = _FakePreferences(initialValue: true);
    final appBubbleService = _FakeAppBubbleService();
    final controller = SettingsController(
      appBubbleService: appBubbleService,
      preferences: preferences,
      getStoredUserUseCase: GetStoredUserUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      updateProfilePhotoUseCase: UpdateProfilePhotoUseCase(repository),
    );
    Get.put<SettingsController>(controller);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData.dark(),
        initialRoute: AppRoutes.settings,
        getPages: [
          GetPage(name: AppRoutes.settings, page: () => const SettingsView()),
          GetPage(
            name: AppRoutes.subscription,
            page: () => const Scaffold(body: Text('Subscription Screen')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ver plano'));
    await tester.pumpAndSettle();

    expect(find.text('Subscription Screen'), findsOneWidget);
  });

  testWidgets('tablet mantém valores de combustível ao girar a tela', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(1280, 800);
    await _openFuelConsumption(tester);
    final field = find.byType(TextFormField).first;
    expect(tester.getSize(field).width, lessThanOrEqualTo(720));
    await tester.enterText(field, '152,4');
    tester.view.physicalSize = const Size(768, 1024);
    await tester.pumpAndSettle();
    expect(find.text('152,4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calcula e corrige uma medição manual a partir de Ajustes', (
    tester,
  ) async {
    await _openFuelConsumption(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '152,4');
    await tester.enterText(fields.at(1), '12,7');
    await tester.tap(find.text('Calcular'));
    await tester.pumpAndSettle();

    expect(find.text('12,0 km/L'), findsOneWidget);
    expect(find.text('152,4 km'), findsOneWidget);
    expect(find.text('12,7 L'), findsOneWidget);

    await tester.tap(find.text('Ajustar valores'));
    await tester.pumpAndSettle();
    expect(find.text('152,4'), findsOneWidget);
    expect(find.text('12,7'), findsOneWidget);

    await tester.enterText(fields.at(0), '155,575');
    await tester.tap(find.text('Calcular'));
    await tester.pumpAndSettle();
    expect(find.text('12,3 km/L'), findsOneWidget);
    expect(find.text('155,575 km'), findsOneWidget);
  });

  testWidgets('indica qual campo impede o cálculo da medição manual', (
    tester,
  ) async {
    await _openFuelConsumption(tester);
    final distance = find.byType(TextFormField).at(0);
    final liters = find.byType(TextFormField).at(1);
    final error = find.text('Informe um valor maior que zero.');

    for (final value in ['', '0', '-1', '1,2,3']) {
      await tester.enterText(distance, value);
      await tester.enterText(liters, '12,7');
      await tester.tap(find.text('Calcular'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: distance, matching: error), findsOneWidget);
      expect(find.descendant(of: liters, matching: error), findsNothing);

      await tester.enterText(distance, '152,4');
      await tester.enterText(liters, value);
      await tester.tap(find.text('Calcular'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: distance, matching: error), findsNothing);
      expect(find.descendant(of: liters, matching: error), findsOneWidget);
      expect(find.text('Consumo médio de combustível'), findsNothing);
    }
  });

  testWidgets('oferece salvamento explícito após conferir a medição', (
    tester,
  ) async {
    final repository = _FakeFuelMeasurements()..loseNextSaveResponse = true;
    addTearDown(repository.changes.close);
    await _openFuelConsumption(tester, measurements: repository);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '152,4');
    await tester.enterText(fields.at(1), '12,7');
    await tester.tap(find.text('Calcular'));
    await tester.pumpAndSettle();
    expect(find.text('Salvar medição'), findsOneWidget);
    expect(repository.accounts, isEmpty);

    await tester.tap(find.text('Salvar medição'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível salvar a medição. Tente novamente.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Salvar medição'));
    await tester.pumpAndSettle();
    expect(find.text('Medição salva.'), findsOneWidget);
    expect(repository.accounts['account-a']?.single.distanceKm, '152.4');

    await tester.tap(find.text('Ajustar valores'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(0), '127');
    await tester.tap(find.text('Calcular'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar medição'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver histórico'));
    await tester.pumpAndSettle();

    expect(find.text('10,0 km/L'), findsOneWidget);
    expect(find.text('12,0 km/L'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('10,0 km/L')).dy,
      lessThan(tester.getTopLeft(find.text('12,0 km/L')).dy),
    );

    repository.switchAccount('account-b');
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma medição salva.'), findsOneWidget);
    expect(find.text('12,0 km/L'), findsNothing);
    expect(find.text('10,0 km/L'), findsNothing);
  });
}

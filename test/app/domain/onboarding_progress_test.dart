import 'package:direcao_financeira_mobile/app/core/errors/exceptions.dart';
import 'package:direcao_financeira_mobile/app/core/errors/failures.dart';
import 'package:direcao_financeira_mobile/app/data/datasources/onboarding_local_datasource.dart';
import 'package:direcao_financeira_mobile/app/data/repositories/onboarding_repository_impl.dart';
import 'package:direcao_financeira_mobile/app/domain/entities/onboarding_progress_entity.dart';
import 'package:direcao_financeira_mobile/app/domain/services/onboarding_name_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOnboardingLocalDataSource implements OnboardingLocalDataSource {
  final Map<int, OnboardingProgressEntity> storage = {};
  Object? readException;
  Object? writeException;

  @override
  OnboardingProgressEntity? readProgress(int userId) {
    if (readException != null) {
      throw readException!;
    }
    return storage[userId];
  }

  @override
  Future<void> writeProgress(OnboardingProgressEntity progress) async {
    if (writeException != null) {
      throw writeException!;
    }
    storage[progress.userId] = progress;
  }
}

void main() {
  group('OnboardingProgressEntity', () {
    final baseNow = DateTime(2026, 6, 15, 10, 30);

    test(
      'initialForNewUser inicia com pending, lastStep presentation e needsInitialOnboarding true',
      () {
        final progress = OnboardingProgressEntity.initialForNewUser(
          7,
          now: baseNow,
        );

        expect(progress.userId, 7);
        expect(progress.version, OnboardingProgressEntity.currentVersion);
        expect(
          progress.presentationStatus,
          OnboardingPresentationStatus.pending,
        );
        expect(progress.primaryArea, isNull);
        expect(progress.workTrackStatus, OnboardingTrackStatus.notStarted);
        expect(progress.financeTrackStatus, OnboardingTrackStatus.notStarted);
        expect(progress.completedSteps, isEmpty);
        expect(progress.lastStep, OnboardingSteps.presentation);
        expect(progress.updatedAt, baseNow);
        expect(progress.needsInitialOnboarding, isTrue);
        expect(progress.isPresentationCompleted, isFalse);
        expect(progress.isAreaSelectionCompleted, isFalse);
        expect(progress.overallCompletionProgress, 0.0);
      },
    );

    test('toJson e fromJson preservam todos os campos no round-trip', () {
      final original = OnboardingProgressEntity(
        userId: 42,
        version: 2,
        presentationStatus: OnboardingPresentationStatus.completed,
        primaryArea: OnboardingArea.work,
        workTrackStatus: OnboardingTrackStatus.inProgress,
        financeTrackStatus: OnboardingTrackStatus.completed,
        completedSteps: const {
          OnboardingSteps.presentation,
          OnboardingSteps.areaSelection,
          OnboardingSteps.financeAccountSetup,
        },
        lastStep: OnboardingSteps.workTrackEntry,
        updatedAt: baseNow,
      );

      final json = original.toJson();
      final decoded = OnboardingProgressEntity.fromJson(json);

      expect(decoded, equals(original));
      expect(decoded.userId, 42);
      expect(decoded.version, 2);
      expect(
        decoded.presentationStatus,
        OnboardingPresentationStatus.completed,
      );
      expect(decoded.primaryArea, OnboardingArea.work);
      expect(decoded.workTrackStatus, OnboardingTrackStatus.inProgress);
      expect(decoded.financeTrackStatus, OnboardingTrackStatus.completed);
      expect(decoded.completedSteps, {
        OnboardingSteps.presentation,
        OnboardingSteps.areaSelection,
        OnboardingSteps.financeAccountSetup,
      });
      expect(decoded.lastStep, OnboardingSteps.workTrackEntry);
      expect(decoded.updatedAt, baseNow);
    });

    test('fromJson lida com campos ausentes, nulos ou corrompidos', () {
      final emptyDecoded = OnboardingProgressEntity.fromJson(const {});
      expect(emptyDecoded.userId, 0);
      expect(emptyDecoded.version, OnboardingProgressEntity.currentVersion);
      expect(
        emptyDecoded.presentationStatus,
        OnboardingPresentationStatus.pending,
      );
      expect(emptyDecoded.primaryArea, isNull);
      expect(emptyDecoded.workTrackStatus, OnboardingTrackStatus.notStarted);
      expect(emptyDecoded.financeTrackStatus, OnboardingTrackStatus.notStarted);
      expect(emptyDecoded.completedSteps, isEmpty);
      expect(emptyDecoded.lastStep, isNull);
      expect(emptyDecoded.updatedAt, isNull);

      final corruptDecoded = OnboardingProgressEntity.fromJson({
        'userId': 'invalido',
        'version': 'abc',
        'presentationStatus': 'desconhecido',
        'primaryArea': 999,
        'workTrackStatus': null,
        'financeTrackStatus': 'bogus',
        'completedSteps': ['presentation', 123, '', null],
        'lastStep': 456,
        'updatedAt': 'data-invalida',
      });

      expect(corruptDecoded.userId, 0);
      expect(corruptDecoded.version, OnboardingProgressEntity.currentVersion);
      expect(
        corruptDecoded.presentationStatus,
        OnboardingPresentationStatus.pending,
      );
      expect(corruptDecoded.primaryArea, isNull);
      expect(corruptDecoded.workTrackStatus, OnboardingTrackStatus.notStarted);
      expect(
        corruptDecoded.financeTrackStatus,
        OnboardingTrackStatus.notStarted,
      );
      expect(corruptDecoded.completedSteps, {OnboardingSteps.presentation});
      expect(corruptDecoded.lastStep, isNull);
      expect(corruptDecoded.updatedAt, isNull);
    });

    test(
      'markPresentationInProgress promove pending para inProgress e nao regride completed',
      () {
        final pending = OnboardingProgressEntity.initialForNewUser(1);
        final inProgress = pending.markPresentationInProgress(now: baseNow);

        expect(
          inProgress.presentationStatus,
          OnboardingPresentationStatus.inProgress,
        );
        expect(inProgress.lastStep, OnboardingSteps.presentation);
        expect(inProgress.updatedAt, baseNow);

        final completed = inProgress.markPresentationCompleted(now: baseNow);
        final afterRetry = completed.markPresentationInProgress(
          now: baseNow.add(const Duration(minutes: 5)),
        );

        expect(
          afterRetry.presentationStatus,
          OnboardingPresentationStatus.completed,
        );
      },
    );

    test(
      'markPresentationCompleted marca concluida, adiciona step e define lastStep para presentation quando primaryArea eh null',
      () {
        final initial = OnboardingProgressEntity.initialForNewUser(1);
        final completed = initial.markPresentationCompleted(now: baseNow);

        expect(
          completed.presentationStatus,
          OnboardingPresentationStatus.completed,
        );
        expect(
          completed.completedSteps,
          contains(OnboardingSteps.presentation),
        );
        expect(completed.lastStep, OnboardingSteps.presentation);
        expect(completed.needsInitialOnboarding, isFalse);

        final withArea = completed.selectPrimaryArea(
          OnboardingArea.work,
          now: baseNow,
        );
        final reMarked = withArea.markPresentationCompleted(now: baseNow);
        expect(reMarked.lastStep, OnboardingSteps.workTrackEntry);
      },
    );

    test(
      'selectPrimaryArea(work) conclui apresentacao, define area, promove work para inProgress sem afetar finance e zera needsInitialOnboarding',
      () {
        final initial = OnboardingProgressEntity.initialForNewUser(1);
        final updated = initial.selectPrimaryArea(
          OnboardingArea.work,
          now: baseNow,
        );

        expect(
          updated.presentationStatus,
          OnboardingPresentationStatus.completed,
        );
        expect(updated.primaryArea, OnboardingArea.work);
        expect(updated.workTrackStatus, OnboardingTrackStatus.inProgress);
        expect(updated.financeTrackStatus, OnboardingTrackStatus.notStarted);
        expect(updated.needsInitialOnboarding, isFalse);
        expect(updated.lastStep, OnboardingSteps.workTrackEntry);
        expect(updated.completedSteps, {
          OnboardingSteps.presentation,
          OnboardingSteps.areaSelection,
        });
      },
    );

    test(
      'selectPrimaryArea(finance) conclui apresentacao, define area, promove finance para inProgress sem afetar work e zera needsInitialOnboarding',
      () {
        final initial = OnboardingProgressEntity.initialForNewUser(1);
        final updated = initial.selectPrimaryArea(
          OnboardingArea.finance,
          now: baseNow,
        );

        expect(
          updated.presentationStatus,
          OnboardingPresentationStatus.completed,
        );
        expect(updated.primaryArea, OnboardingArea.finance);
        expect(updated.financeTrackStatus, OnboardingTrackStatus.inProgress);
        expect(updated.workTrackStatus, OnboardingTrackStatus.notStarted);
        expect(updated.needsInitialOnboarding, isFalse);
        expect(updated.lastStep, OnboardingSteps.financeTrackEntry);
        expect(updated.completedSteps, {
          OnboardingSteps.presentation,
          OnboardingSteps.areaSelection,
        });
      },
    );

    test(
      'completeStep calcula overallCompletionProgress nos 4 marcos obrigatorios, promove trilhas ao concluir os 2 marcos e ignora passos opcionais no denominador',
      () {
        var progress = OnboardingProgressEntity.initialForNewUser(1)
            .selectPrimaryArea(OnboardingArea.work, now: baseNow)
            .completeStep(OnboardingSteps.workTrackEntry, now: baseNow)
            .completeStep('optional_tip_step', now: baseNow);

        expect(progress.overallCompletionProgress, 0.0);
        expect(progress.workTrackStatus, OnboardingTrackStatus.inProgress);

        progress = progress.completeStep(
          OnboardingSteps.workRideSimulation,
          now: baseNow,
        );
        expect(progress.overallCompletionProgress, closeTo(0.25, 0.0001));
        expect(progress.workTrackStatus, OnboardingTrackStatus.inProgress);

        progress = progress.completeStep(
          OnboardingSteps.workShiftCloseSimulation,
          now: baseNow,
        );
        expect(progress.overallCompletionProgress, closeTo(0.50, 0.0001));
        expect(progress.workTrackStatus, OnboardingTrackStatus.completed);
        expect(progress.financeTrackStatus, OnboardingTrackStatus.notStarted);

        progress = progress.completeStep(
          OnboardingSteps.financeAccountSetup,
          now: baseNow,
        );
        expect(progress.overallCompletionProgress, closeTo(0.75, 0.0001));
        expect(progress.financeTrackStatus, OnboardingTrackStatus.notStarted);

        progress = progress.completeStep(
          OnboardingSteps.financeTransactionSimulation,
          now: baseNow,
        );
        expect(progress.overallCompletionProgress, closeTo(1.0, 0.0001));
        expect(progress.financeTrackStatus, OnboardingTrackStatus.completed);
        expect(progress.isFullyCompleted, isTrue);

        // Passos opcionais extras nunca alteram o denominador ou impedem 1.0.
        progress = progress.completeStep('another_optional_step', now: baseNow);
        expect(progress.overallCompletionProgress, closeTo(1.0, 0.0001));
      },
    );
  });

  group('OnboardingRepositoryImpl', () {
    late _FakeOnboardingLocalDataSource dataSource;
    late OnboardingRepositoryImpl repository;

    setUp(() {
      dataSource = _FakeOnboardingLocalDataSource();
      repository = OnboardingRepositoryImpl(localDataSource: dataSource);
    });

    test(
      'usuario legado sem registro retorna Right(null) e getProgressSync retorna null',
      () async {
        final result = await repository.getProgress(10);

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => null), isNull);
        expect(repository.getProgressSync(10), isNull);
      },
    );

    test('isola persistencia por userId sem colisao entre usuarios', () async {
      final user1Progress = OnboardingProgressEntity.initialForNewUser(
        1,
      ).selectPrimaryArea(OnboardingArea.work);
      final user2Progress = OnboardingProgressEntity.initialForNewUser(
        2,
      ).selectPrimaryArea(OnboardingArea.finance);

      final save1 = await repository.saveProgress(user1Progress);
      final save2 = await repository.saveProgress(user2Progress);

      expect(save1.isRight(), isTrue);
      expect(save2.isRight(), isTrue);

      final loaded1 = await repository.getProgress(1);
      final loaded2 = await repository.getProgress(2);

      expect(loaded1.getOrElse(() => null)?.primaryArea, OnboardingArea.work);
      expect(
        loaded2.getOrElse(() => null)?.primaryArea,
        OnboardingArea.finance,
      );
      expect(repository.getProgressSync(1)?.primaryArea, OnboardingArea.work);
      expect(
        repository.getProgressSync(2)?.primaryArea,
        OnboardingArea.finance,
      );
    });

    test(
      'userId invalido (<= 0) retorna Left(ValidationFailure) e null no sync',
      () async {
        final getZero = await repository.getProgress(0);
        final getNegative = await repository.getProgress(-3);
        final saveZero = await repository.saveProgress(
          OnboardingProgressEntity.initialForNewUser(0),
        );
        final saveNegative = await repository.saveProgress(
          OnboardingProgressEntity.initialForNewUser(-1),
        );

        expect(getZero.fold((l) => l, (_) => null), isA<ValidationFailure>());
        expect(
          getNegative.fold((l) => l, (_) => null),
          isA<ValidationFailure>(),
        );
        expect(saveZero.fold((l) => l, (_) => null), isA<ValidationFailure>());
        expect(
          saveNegative.fold((l) => l, (_) => null),
          isA<ValidationFailure>(),
        );
        expect(repository.getProgressSync(0), isNull);
        expect(repository.getProgressSync(-1), isNull);
      },
    );

    test(
      'excecoes de leitura e escrita retornam Left(DatabaseFailure) e getProgressSync retorna null',
      () async {
        dataSource.readException = const LocalDataSourceException(
          'erro de leitura',
        );
        dataSource.writeException = const LocalDataSourceException(
          'erro de escrita',
        );

        final readResult = await repository.getProgress(1);
        final writeResult = await repository.saveProgress(
          OnboardingProgressEntity.initialForNewUser(1),
        );

        expect(readResult.fold((l) => l, (_) => null), isA<DatabaseFailure>());
        expect(writeResult.fold((l) => l, (_) => null), isA<DatabaseFailure>());
        expect(repository.getProgressSync(1), isNull);
      },
    );
  });

  group('OnboardingNameFormatter', () {
    test('formata nome simples corretamente', () {
      expect(
        OnboardingNameFormatter.extractFirstName('Samuel Vitor'),
        'Samuel',
      );
      expect(
        OnboardingNameFormatter.formatWelcomeEyebrow('Samuel Vitor'),
        'BEM-VINDO, SAMUEL!',
      );
    });

    test('ignora espacos extras ao extrair primeiro nome', () {
      expect(
        OnboardingNameFormatter.extractFirstName('   Maria   Silva  '),
        'Maria',
      );
      expect(
        OnboardingNameFormatter.formatWelcomeEyebrow('   Maria   Silva  '),
        'BEM-VINDO, MARIA!',
      );
    });

    test('preserva acentos e hifen em nomes compostos', () {
      expect(
        OnboardingNameFormatter.extractFirstName('João-Pedro Souza'),
        'João-Pedro',
      );
      expect(
        OnboardingNameFormatter.formatWelcomeEyebrow('João-Pedro Souza'),
        'BEM-VINDO, JOÃO-PEDRO!',
      );
    });

    test('retorna null e saudacao generica para entradas invalidas', () {
      const invalidNames = <String?>[
        '',
        '   ',
        null,
        'null',
        'NULL',
        'samuel@test.com',
      ];

      for (final rawName in invalidNames) {
        expect(OnboardingNameFormatter.extractFirstName(rawName), isNull);
        expect(
          OnboardingNameFormatter.formatWelcomeEyebrow(rawName),
          'BEM-VINDO!',
        );
      }
    });
  });
}

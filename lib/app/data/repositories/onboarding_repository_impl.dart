import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/onboarding_progress_entity.dart';
import '../../domain/repositories/i_onboarding_repository.dart';
import '../datasources/onboarding_local_datasource.dart';

class OnboardingRepositoryImpl implements IOnboardingRepository {
  final OnboardingLocalDataSource localDataSource;

  const OnboardingRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, OnboardingProgressEntity?>> getProgress(
    int userId,
  ) async {
    if (userId <= 0) {
      return Left(
        ValidationFailure('ID de usuario invalido para consultar onboarding.'),
      );
    }

    try {
      final progress = localDataSource.readProgress(userId);
      return Right(progress);
    } catch (e) {
      return Left(DatabaseFailure('Erro ao carregar progresso do onboarding.'));
    }
  }

  @override
  OnboardingProgressEntity? getProgressSync(int userId) {
    if (userId <= 0) {
      return null;
    }

    try {
      return localDataSource.readProgress(userId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, OnboardingProgressEntity>> saveProgress(
    OnboardingProgressEntity progress,
  ) async {
    if (progress.userId <= 0) {
      return Left(
        ValidationFailure('ID de usuario invalido para salvar onboarding.'),
      );
    }

    try {
      await localDataSource.writeProgress(progress);
      return Right(progress);
    } catch (e) {
      return Left(DatabaseFailure('Erro ao salvar progresso do onboarding.'));
    }
  }
}

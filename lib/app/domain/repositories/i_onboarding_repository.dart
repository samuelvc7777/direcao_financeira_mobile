import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/onboarding_progress_entity.dart';

abstract class IOnboardingRepository {
  Future<Either<Failure, OnboardingProgressEntity?>> getProgress(int userId);
  OnboardingProgressEntity? getProgressSync(int userId);
  Future<Either<Failure, OnboardingProgressEntity>> saveProgress(
    OnboardingProgressEntity progress,
  );
}

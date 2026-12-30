import 'package:get_storage/get_storage.dart';
import '../../core/errors/exceptions.dart';
import '../../domain/entities/onboarding_progress_entity.dart';

abstract class OnboardingLocalDataSource {
  OnboardingProgressEntity? readProgress(int userId);
  Future<void> writeProgress(OnboardingProgressEntity progress);
}

class OnboardingLocalDataSourceImpl implements OnboardingLocalDataSource {
  final GetStorage storage;

  const OnboardingLocalDataSourceImpl({required this.storage});

  static String storageKeyForUser(int userId) => 'onboarding_progress_$userId';

  @override
  OnboardingProgressEntity? readProgress(int userId) {
    try {
      final raw = storage.read(storageKeyForUser(userId));
      if (raw is! Map) {
        return null;
      }

      return OnboardingProgressEntity.fromJson(Map<String, dynamic>.from(raw));
    } on LocalDataSourceException {
      rethrow;
    } catch (e) {
      throw LocalDataSourceException('Erro ao ler progresso do onboarding: $e');
    }
  }

  @override
  Future<void> writeProgress(OnboardingProgressEntity progress) async {
    try {
      await storage.write(
        storageKeyForUser(progress.userId),
        progress.toJson(),
      );
    } on LocalDataSourceException {
      rethrow;
    } catch (e) {
      throw LocalDataSourceException(
        'Erro ao salvar progresso do onboarding: $e',
      );
    }
  }
}

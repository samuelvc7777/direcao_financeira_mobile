import 'package:get/get.dart';

import '../../../domain/usecases/create_detected_ride_usecase.dart';
import '../../../domain/usecases/get_rides_usecase.dart';
import 'import_ride_photo_controller.dart';

class ImportRidePhotoBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ImportRidePhotoController>(
      () => ImportRidePhotoController(
        createFinishedRideUseCase: Get.find<CreateFinishedRideUseCase>(),
        updateFinishedRideUseCase: Get.find<UpdateFinishedRideUseCase>(),
        getRidesUseCase: Get.isRegistered<GetRidesUseCase>()
            ? Get.find<GetRidesUseCase>()
            : GetRidesUseCase(Get.find()),
      ),
    );
  }
}

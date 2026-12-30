import 'package:get/get.dart';
import '../controllers/riders_controller.dart';
import '../controllers/shop_riders_controller.dart';

class RidersBinding extends Bindings {
  @override
  void dependencies() {
    // Only the one the signed-in role's page uses is ever created.
    Get.lazyPut<RidersController>(() => RidersController());
    Get.lazyPut<ShopRidersController>(() => ShopRidersController());
  }
}

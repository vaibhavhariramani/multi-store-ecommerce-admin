import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../../../../models/RiderAccount.dart';
import '../../../../services/data_service.dart';
import '../../../../services/fetch_data.dart';

/// Riders apply in the delivery app; a platform admin approves them here.
/// firestore.rules only lets a platform admin change `riderApproved`.
class RidersController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxList<RiderAccount> riders = <RiderAccount>[].obs;
  final RxSet<String> saving = <String>{}.obs;
  StreamSubscription<QuerySnapshot>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = FetchService.to.riders().listen((snapshot) {
      final List<RiderAccount> all = snapshot.docs
          .map((doc) => RiderAccount.fromMap(
              doc.id, doc.data() as Map<String, dynamic>))
          .toList()
        // Waiting riders first, then by name.
        ..sort((a, b) => a.approved == b.approved
            ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
            : (a.approved ? 1 : -1));
      riders.assignAll(all);
      error.value = null;
      isLoading.value = false;
    }, onError: (Object e) {
      Get.log('Unable to load riders: $e');
      error.value = 'Could not load riders.';
      isLoading.value = false;
    });
  }

  Future<bool> setApproved(RiderAccount rider, bool approved) async {
    saving.add(rider.id);
    try {
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(rider.id)
          .update({'riderApproved': approved});
      DataService.to.CreateLogs(
          action: '${approved ? 'Approved' : 'Suspended'} rider ${rider.name}');
      return true;
    } catch (e) {
      Get.log('Unable to update rider ${rider.id}: $e');
      return false;
    } finally {
      saving.remove(rider.id);
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}

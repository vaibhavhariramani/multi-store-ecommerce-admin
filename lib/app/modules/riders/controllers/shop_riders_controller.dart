import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';

import '../../../../models/ShopRider.dart';
import '../../../../services/fetch_data.dart';

/// A shop admin's own riders and the invitations waiting for an answer.
class ShopRidersController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxList<ShopRider> riders = <ShopRider>[].obs;
  final RxList<RiderInvite> invites = <RiderInvite>[].obs;
  String? _shopId;
  final List<StreamSubscription<QuerySnapshot>> _subscriptions = [];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    _cancel();
    _shopId = await FetchService.to.fetchShopId();
    if (isClosed) return;
    final String? shopId = _shopId;
    if (shopId == null) {
      error.value = 'Set up your shop first, then add riders here.';
      isLoading.value = false;
      return;
    }
    _subscriptions.add(FetchService.to.shopRiders(shopId).listen((snapshot) {
      riders.assignAll(snapshot.docs
          .map((doc) =>
              ShopRider.fromMap(doc.id, doc.data() as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));
      isLoading.value = false;
      _showNow();
    }, onError: _failed));
    _subscriptions.add(FetchService.to.riderInvites(shopId).listen((snapshot) {
      invites.assignAll(snapshot.docs.map((doc) =>
          RiderInvite.fromMap(doc.id, doc.data() as Map<String, dynamic>)));
      _showNow();
    }, onError: _failed));
  }

  /// Inside the dashboard shell a change on an idle page doesn't always
  /// schedule a frame, so it would only show at the next tap.
  void _showNow() => SchedulerBinding.instance.ensureVisualUpdate();

  void _failed(Object e) {
    Get.log('Unable to load shop riders: $e');
    error.value = 'Could not load your riders.';
    isLoading.value = false;
  }

  /// Returns an error message, or null once the invitation is in [invites].
  Future<String?> invite({required String name, required String contact}) async {
    final ({String email, String phone}) to = riderContact(contact);
    try {
      await FirebaseFunctions.instance.httpsCallable('inviteShopRider').call({
        'shopId': _shopId,
        'name': name.trim(),
        'email': to.email,
        'phone': to.phone,
      });
      return null;
    } on FirebaseFunctionsException catch (e) {
      Get.log('Unable to invite a rider: ${e.code} ${e.message}');
      const Set<String> ours = {
        'invalid-argument',
        'permission-denied',
        'resource-exhausted',
      };
      return ours.contains(e.code) && e.message != null
          ? e.message
          : 'Could not create the invitation. Please try again.';
    } catch (e) {
      Get.log('Unable to invite a rider: $e');
      return 'Could not create the invitation. Please try again.';
    }
  }

  Future<bool> cancelInvite(RiderInvite invite) =>
      _delete('RiderInvites', invite.id);

  Future<bool> remove(ShopRider rider) => _delete('ShopRiders', rider.id);

  Future<bool> _delete(String collection, String id) async {
    try {
      await FirebaseFirestore.instance.collection(collection).doc(id).delete();
      return true;
    } catch (e) {
      Get.log('Unable to delete $collection/$id: $e');
      return false;
    }
  }

  void _cancel() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void onClose() {
    _cancel();
    super.onClose();
  }
}

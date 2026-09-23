import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

/// Super-admin-only campaign composer/scheduler. Campaigns are sent by
/// `sendScheduledPromotionalCampaigns` in functions/index.js (a scheduled
/// Cloud Function that runs every 15 minutes) — this controller only
/// creates/edits/lists the campaign docs themselves.
class PromotionsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxBool isLoading = true.obs;
  final RxList<Map<String, dynamic>> campaigns = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    isLoading(true);
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
          .collection('PromotionalCampaigns')
          .orderBy('scheduledAt', descending: true)
          .get();
      campaigns.assignAll(snap.docs.map((d) => {'id': d.id, ...d.data()}));
    } catch (e) {
      print('Error loading promotional campaigns: $e');
    } finally {
      isLoading(false);
    }
  }

  Future<void> reload() => _load();

  /// audienceScope is one of 'all_shop_admins' | 'by_region' | 'by_country'.
  Future<String?> createCampaign({
    required String subject,
    required String htmlBody,
    required String audienceScope,
    String? regionId,
    String? country,
    required DateTime scheduledAt,
  }) async {
    try {
      await _firestore.collection('PromotionalCampaigns').add({
        'subject': subject,
        'htmlBody': htmlBody,
        'audienceScope': audienceScope,
        if (regionId != null) 'regionId': regionId,
        if (country != null) 'country': country,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'status': 'scheduled',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _load();
      return null;
    } catch (e) {
      return 'Could not schedule the campaign: $e';
    }
  }

  Future<void> cancelCampaign(String id) async {
    await _firestore.collection('PromotionalCampaigns').doc(id).update({'status': 'draft'});
    await _load();
  }
}

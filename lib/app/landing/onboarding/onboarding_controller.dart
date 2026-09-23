import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../../models/storefront/storefront_config.dart';
import '../../../services/auth_service.dart';
import '../../../services/storefront_service.dart';

/// Shared state across the onboarding wizard's steps (password, region,
/// shop details, products). One instance lives for the lifetime of the
/// wizard - each step reads/writes into it rather than passing data through
/// constructor params, since later steps (e.g. "add products") need the
/// shop id created by an earlier one.
class OnboardingController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final RxInt currentStep = 0.obs;
  final RxBool isBusy = false.obs;
  final RxString errorMessage = ''.obs;

  final RxBool passwordSet = false.obs;

  /// Raw `{id, Country, RegionHeadID, ShopsList, ...}` maps as stored in
  /// `Regions` - no dedicated model class exists for this collection
  /// anywhere in the app (confirmed: Regions/Countries are handled as
  /// plain maps everywhere they're read).
  final RxList<Map<String, dynamic>> allRegions = <Map<String, dynamic>>[].obs;
  final RxString selectedCountry = ''.obs;
  final Rx<Map<String, dynamic>?> selectedRegion = Rx<Map<String, dynamic>?>(null);

  final RxString shopId = ''.obs;
  final RxString shopName = ''.obs;

  List<String> get countries =>
      allRegions.map((r) => r['Country']?.toString() ?? '').where((c) => c.isNotEmpty).toSet().toList()..sort();

  List<Map<String, dynamic>> get regionsForSelectedCountry => allRegions
      .where((r) => (r['Country']?.toString() ?? '') == selectedCountry.value)
      .toList();

  @override
  void onInit() {
    super.onInit();
    _loadRegions();
  }

  /// `Regions` is publicly readable (see firestore.rules) and small enough
  /// platform-wide to fetch in one go - there's no Countries-first lookup
  /// in live use anywhere else in the app to build on (that collection is
  /// deprecated/unread - see FetchService's own doc comments), so this
  /// derives the Country list from Regions directly instead.
  Future<void> _loadRegions() async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap =
          await _firestore.collection('Regions').get();
      allRegions.assignAll(snap.docs.map((d) => {'id': d.id, ...d.data()}));
    } catch (e) {
      print('Error loading regions for onboarding: $e');
    }
  }

  Future<bool> setNewPassword(String newPassword) async {
    isBusy(true);
    errorMessage('');
    try {
      await FirebaseAuth.instance.currentUser?.updatePassword(newPassword);
      passwordSet(true);
      return true;
    } catch (e) {
      errorMessage('Could not set your password: $e');
      return false;
    } finally {
      isBusy(false);
    }
  }

  /// Creates the shop's Firestore doc (the first shop-creation code path in
  /// this app - shops were previously always seeded by hand), reserves its
  /// public store-code slug, and seeds a default Storefront draft+published
  /// pair so the shop has a working (if minimal) public page immediately.
  Future<bool> createShop({
    required String name,
    required String category,
    required String address,
    required String phoneNumber,
    required String openingTime,
    required String closingTime,
    required String currencyType,
    required String brandColorHex,
    required String logoUrl,
  }) async {
    final String? uid = AuthService.to.user.value?.id ?? FirebaseAuth.instance.currentUser?.uid;
    final Map<String, dynamic>? region = selectedRegion.value;
    if (uid == null || region == null) {
      errorMessage('Missing account or region — please go back and try again.');
      return false;
    }
    isBusy(true);
    errorMessage('');
    try {
      final DocumentReference<Map<String, dynamic>> shopRef =
          _firestore.collection('Shops').doc();
      final DateTime now = DateTime.now();
      // 14-day free trial for a self-service shop - there's no existing
      // plan/billing concept anywhere in this app to draw a real number
      // from, so this is a placeholder default, easy to change later.
      final DateTime trialEnds = now.add(const Duration(days: 14));
      await shopRef.set({
        'id': shopRef.id,
        'name': name,
        'imgToken': logoUrl,
        'brandColor': brandColorHex,
        'phone_number': phoneNumber,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'ShopCategory': category,
        'address': address,
        'shopAdmin': uid,
        'currencyType': currencyType,
        'regionId': region['id'],
        'Country': region['Country'],
        'isactive': true,
        'rating': 0.0,
        'subscription': {
          'subcription_subcribed_date': Timestamp.fromDate(now),
          'subcription_expiry_date': Timestamp.fromDate(trialEnds),
        },
      });
      shopId.value = shopRef.id;
      shopName.value = name;

      final String slugBase = StorefrontService.to.slugify(name);
      String slug = slugBase.isEmpty ? 'shop-${shopRef.id.substring(0, 6)}' : slugBase;
      if (await StorefrontService.to.isStoreCodeAvailable(slug) == false) {
        slug = '$slug-${shopRef.id.substring(0, 4)}';
      }
      await StorefrontService.to.claimStoreCode(shopRef.id, slug);

      final StorefrontConfig defaultConfig = const StorefrontConfig().copyWith(
        branding: const StorefrontBranding().copyWith(storeName: name, logoUrl: logoUrl),
        theme: const StorefrontTheme().copyWith(primaryColor: brandColorHex),
        storeDetails: const StoreDetails().copyWith(
          address: address,
          openingTime: openingTime,
          closingTime: closingTime,
          phoneNumber: phoneNumber,
        ),
      );
      await StorefrontService.to.saveDraft(shopRef.id, defaultConfig);
      await StorefrontService.to.publish(shopRef.id);

      return true;
    } catch (e) {
      errorMessage('Could not create your shop: $e');
      return false;
    } finally {
      isBusy(false);
    }
  }

  /// Fixed, code-defined welcome template - only promotional campaigns are
  /// meant to be super-admin-editable, per the original ask.
  Future<void> sendWelcomeEmail() async {
    final String? email = AuthService.to.user.value?.email ?? FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;
    try {
      await _firestore.collection('mail').add({
        'to': [email],
        'message': {
          'subject': 'Welcome to Local Bazaar!',
          'html': '''
            <p>Hi ${AuthService.to.user.value?.fullname ?? ''},</p>
            <p>Your store <strong>${shopName.value}</strong> is live on Local Bazaar.</p>
            <p>You can manage products, orders, and your storefront any time from your dashboard.</p>
            <p>— The Local Bazaar Team</p>
          ''',
        },
      });
    } catch (e) {
      print('Error queuing welcome email: $e');
    }
  }
}

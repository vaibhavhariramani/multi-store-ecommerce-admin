import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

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
  final RxString storeCode = ''.obs;

  /// Answered on the "what do you sell?" step. Drives the shop's category
  /// (so the shop-details form doesn't have to ask again) and the copy on
  /// the first-product step.
  final RxString shopCategory = ''.obs;

  /// Collected at sign-up (see SignUpController, which writes these onto
  /// the Users doc) and read back here so the wizard can greet the owner
  /// by name and pre-fill what they already told us instead of asking
  /// twice.
  final RxString ownerName = ''.obs;
  final RxString businessName = ''.obs;
  final RxString ownerPhone = ''.obs;

  static const String _progressKey = 'onboarding_progress';

  List<String> get countries =>
      allRegions.map((r) => r['Country']?.toString() ?? '').where((c) => c.isNotEmpty).toSet().toList()..sort();

  /// `Regions` docs are not guaranteed to carry a `Country` field - the
  /// live collection's existing documents don't (see
  /// FetchService.fetchRegionsForCountry's own note about this), which
  /// made the country dropdown render with zero items and left the whole
  /// step unusable: there was nothing to pick, so the market list below
  /// it could never be reached. When no region declares a country, the
  /// country question is skipped entirely and every market is offered
  /// directly.
  bool get hasCountryData => countries.isNotEmpty;

  List<Map<String, dynamic>> get regionsForSelectedCountry {
    if (!hasCountryData) return allRegions;
    if (selectedCountry.value.isEmpty) return const [];
    return allRegions
        .where((r) => (r['Country']?.toString() ?? '') == selectedCountry.value)
        .toList();
  }

  /// A market's human name, built from the fields the live `Regions` docs
  /// actually carry (`RegionMarketName` = the market, `Region` = its
  /// city). The document id - a random Firestore id like
  /// `OBLjxP2g00FVSYxmsxG3` - was being shown to shop owners as if it
  /// were a place name; it's only used now as a last-resort fallback for
  /// a doc carrying neither field.
  String regionDisplayName(Map<String, dynamic> region) {
    final String market = (region['RegionMarketName'] ?? '').toString().trim();
    final String city = (region['Region'] ?? '').toString().trim();
    if (market.isNotEmpty && city.isNotEmpty) return '$market, $city';
    if (city.isNotEmpty) return city;
    if (market.isNotEmpty) return market;
    return (region['id'] ?? '').toString();
  }

  @override
  void onInit() {
    super.onInit();
    _restoreProgress();
    _loadProfile();
    _loadRegions();
  }

  /// Onboarding answers survive a refresh or an accidental tab close -
  /// nobody should have to answer the same questions twice because their
  /// browser reloaded. Only the answers live here; the shop id is
  /// deliberately re-derived from Firestore rather than trusted from
  /// local storage.
  void _restoreProgress() {
    try {
      final Map<String, dynamic>? saved =
          (GetStorage().read(_progressKey) as Map?)?.cast<String, dynamic>();
      if (saved == null) return;
      currentStep.value = (saved['step'] as int?) ?? 0;
      shopCategory.value = (saved['category'] as String?) ?? '';
      selectedCountry.value = (saved['country'] as String?) ?? '';
      passwordSet.value = (saved['passwordSet'] as bool?) ?? false;
      shopId.value = (saved['shopId'] as String?) ?? '';
      shopName.value = (saved['shopName'] as String?) ?? '';
    } catch (_) {
      // A malformed/partial saved payload should never block onboarding -
      // fall through and start fresh.
    }
  }

  void saveProgress() {
    try {
      GetStorage().write(_progressKey, {
        'step': currentStep.value,
        'category': shopCategory.value,
        'country': selectedCountry.value,
        'passwordSet': passwordSet.value,
        'shopId': shopId.value,
        'shopName': shopName.value,
      });
    } catch (_) {
      // Storage being unavailable (private browsing, blocked site data)
      // costs resumability, not the flow itself.
    }
  }

  void clearProgress() {
    try {
      GetStorage().remove(_progressKey);
    } catch (_) {}
  }

  void goToStep(int step) {
    currentStep.value = step;
    saveProgress();
  }

  Future<void> _loadProfile() async {
    final String? uid = AuthService.to.user.value?.id ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap =
          await _firestore.collection('Users').doc(uid).get();
      final Map<String, dynamic>? data = snap.data();
      if (data == null) return;
      ownerName.value = (data['fullname'] ?? '').toString();
      businessName.value = (data['businessName'] ?? '').toString();
      ownerPhone.value = (data['phone'] ?? '').toString();
      if (shopName.value.isEmpty) shopName.value = businessName.value;
    } catch (e) {
      print('Error loading profile for onboarding: $e');
    }
  }

  /// First name only - "Hi Rina" reads like a person wrote it, "Hi Rina
  /// Kapoor" reads like a mail merge.
  String get ownerFirstName {
    final String name = ownerName.value.trim();
    if (name.isEmpty) return '';
    return name.split(RegExp(r'\s+')).first;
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
      saveProgress();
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
      final String slug = slugBase.isEmpty ? 'shop-${shopRef.id.substring(0, 6)}' : slugBase;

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

      // These two don't depend on each other, so they go out together
      // rather than one after the other. Claiming the code no longer
      // does a separate "is it free?" read first either - the claim runs
      // in a transaction that already fails if the slug is taken, so the
      // collision is handled by retrying with a suffix instead of by
      // paying for an extra round trip on every single sign-up. What
      // used to be five sequential Firestore round trips after the shop
      // doc is now two.
      final List<dynamic> results = await Future.wait([
        StorefrontService.to.claimStoreCode(shopRef.id, slug),
        StorefrontService.to.seedInitialStorefront(shopRef.id, defaultConfig),
      ]);

      final String? claimError = results.first as String?;
      if (claimError == null) {
        storeCode.value = slug;
      } else {
        final String fallbackSlug = '$slug-${shopRef.id.substring(0, 4)}';
        final String? retryError =
            await StorefrontService.to.claimStoreCode(shopRef.id, fallbackSlug);
        // A shop without a public slug is still a working shop (it just
        // isn't reachable by a pretty URL yet, and Settings can set one
        // later), so this doesn't fail the whole sign-up.
        if (retryError == null) storeCode.value = fallbackSlug;
      }

      saveProgress();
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

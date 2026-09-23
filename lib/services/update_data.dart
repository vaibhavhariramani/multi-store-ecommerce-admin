import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

import 'auth_service.dart';

class UpdateService extends GetxService {
  static UpdateService get to => Get.find<UpdateService>();
  final FirebaseFirestore Collection = FirebaseFirestore.instance;

  /// Emails the shop's owner (via the `mail` collection - see the Trigger
  /// Email extension setup) and writes a `Notifications` doc they'll see
  /// the next time they open the admin panel (HomeView surfaces any
  /// `targetType: 'shop_admin_alert'` notification addressed to the
  /// logged-in shop admin as a persistent banner - see HomeController).
  /// Best-effort: a failure here doesn't roll back the restrict/delete
  /// itself, since the shop's actual status change already succeeded.
  Future<void> _notifyShopOwner({
    required String shopId,
    required String shopName,
    required String action, // 'restricted' or 'deleted'
    String? reason,
  }) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> shopSnap =
          await Collection.collection('Shops').doc(shopId).get();
      final String? shopAdminUid = shopSnap.data()?['shopAdmin'] as String?;
      if (shopAdminUid == null || shopAdminUid.isEmpty) return;

      final DocumentSnapshot<Map<String, dynamic>> userSnap =
          await Collection.collection('Users').doc(shopAdminUid).get();
      final String? email = userSnap.data()?['email'] as String?;
      final String? ownerName = userSnap.data()?['fullname'] as String?;

      final String reasonClause = (reason != null && reason.trim().isNotEmpty)
          ? ' Reason given: $reason.'
          : '';
      final String title = action == 'deleted' ? 'Your shop has been removed' : 'Your shop has been suspended';
      final String body =
          'Your shop "$shopName" has been $action by a Local Bazaar region administrator.$reasonClause';

      await Collection.collection('Notifications').add({
        'title': title,
        'body': body,
        'targetType': 'shop_admin_alert',
        'targetUserId': shopAdminUid,
        'targetShopId': shopId,
        'targetShopName': shopName,
        'createdBy': AuthService.to.user.value?.id,
        'createdByName': AuthService.to.user.value?.fullname,
        'createdOn': FieldValue.serverTimestamp(),
      });

      if (email != null && email.isNotEmpty) {
        await Collection.collection('mail').add({
          'to': [email],
          'message': {
            'subject': title,
            'html': '''
              <p>Hi ${ownerName ?? ''},</p>
              <p>$body</p>
              <p>If you believe this is a mistake, please contact Local Bazaar support.</p>
            ''',
          },
        });
      }
    } catch (e) {
      print('Error notifying shop owner for $shopId: $e');
    }
  }

  Future<bool> deleteShop({
    required String shopId,
  }) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> shopSnap =
          await Collection.collection('Shops').doc(shopId).get();
      final String shopName = shopSnap.data()?['name'] as String? ?? 'your shop';
      await Collection.collection('Shops').doc(shopId).update({
        'isactive': false,
      });
      print('Shop $shopId marked inactive');
      await _notifyShopOwner(shopId: shopId, shopName: shopName, action: 'deleted');
      return true;
    } catch (e) {
      print('Error deleting shop $shopId: $e');
      return false;
    }
  }

  /// A reversible suspension (see reinstateShop) — distinct from
  /// [deleteShop]'s soft delete. Both set `isactive: false` (so the shop
  /// disappears from customer-facing listings either way), but only a
  /// restriction is meant to be lifted later, which is why it's tracked
  /// with its own `restricted`/`restrictionReason`/`restrictedBy` fields
  /// rather than reusing delete's plain isactive flip.
  Future<bool> restrictShop({
    required String shopId,
    required String reason,
  }) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> shopSnap =
          await Collection.collection('Shops').doc(shopId).get();
      final String shopName = shopSnap.data()?['name'] as String? ?? 'your shop';
      await Collection.collection('Shops').doc(shopId).update({
        'isactive': false,
        'restricted': true,
        'restrictionReason': reason,
        'restrictedAt': FieldValue.serverTimestamp(),
        'restrictedBy': AuthService.to.user.value?.id,
      });
      await _notifyShopOwner(shopId: shopId, shopName: shopName, action: 'restricted', reason: reason);
      return true;
    } catch (e) {
      print('Error restricting shop $shopId: $e');
      return false;
    }
  }

  Future<bool> reinstateShop({required String shopId}) async {
    try {
      await Collection.collection('Shops').doc(shopId).update({
        'isactive': true,
        'restricted': false,
        'restrictionReason': FieldValue.delete(),
        'restrictedAt': FieldValue.delete(),
        'restrictedBy': FieldValue.delete(),
      });
      return true;
    } catch (e) {
      print('Error reinstating shop $shopId: $e');
      return false;
    }
  }

  /// Updates the fields the client app reads to render a shop's storefront
  /// (name, contact info, and branding: logo/banners/accent color).
  Future<bool> updateShopBranding({
    required String shopId,
    required String name,
    required String about,
    required String phoneNumber,
    required String address,
    required String? imgToken,
    required List<String> bannerUrls,
    required String? brandColor,
  }) async {
    try {
      await Collection.collection('Shops').doc(shopId).update({
        'name': name,
        'about': about,
        'phone_number': phoneNumber,
        'address': address,
        'imgToken': imgToken,
        'bannerUrls': bannerUrls,
        'brandColor': brandColor,
      });
      return true;
    } catch (e) {
      print('Error updating shop branding for $shopId: $e');
      return false;
    }
  }
}

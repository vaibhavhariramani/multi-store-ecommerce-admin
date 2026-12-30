import 'package:cloud_firestore/cloud_firestore.dart';

import 'RiderAccount.dart';

/// The rider app on the web, for people who don't have it installed.
const String riderAppUrl = 'https://local-bazaar-delivery.web.app';

/// One of a shop's own riders (`ShopRiders/{shopId}_{riderId}`): someone who
/// accepted the shop's invitation in the delivery app.
class ShopRider {
  final String id;
  final String riderId;
  final String name;
  final String phone;
  final String? photoUrl;

  const ShopRider({
    required this.id,
    required this.riderId,
    required this.name,
    this.phone = '',
    this.photoUrl,
  });

  factory ShopRider.fromMap(String id, Map<String, dynamic> data) {
    final String name = (data['riderName'] ?? '').toString();
    return ShopRider(
      id: id,
      riderId: (data['riderId'] ?? '').toString(),
      name: name.isEmpty ? 'Rider' : name,
      phone: (data['riderPhone'] ?? '').toString(),
      photoUrl: data['riderPhotoUrl']?.toString(),
    );
  }

  /// As the order page's rider list shows them.
  RiderAccount toAccount() =>
      RiderAccount(id: riderId, name: name, phone: phone, photoUrl: photoUrl);
}

/// An invitation to ride for a shop (`RiderInvites/{id}`).
class RiderInvite {
  final String id;
  final String name;
  final String contact;
  final String phone;
  final String code;
  final String shopName;
  final bool declined;
  final DateTime? expiresAt;

  const RiderInvite({
    required this.id,
    required this.code,
    this.name = '',
    this.contact = '',
    this.phone = '',
    this.shopName = '',
    this.declined = false,
    this.expiresAt,
  });

  factory RiderInvite.fromMap(String id, Map<String, dynamic> data) {
    final String email = (data['email'] ?? '').toString();
    final String phone = (data['phone'] ?? '').toString();
    final dynamic expires = data['expiresAt'];
    return RiderInvite(
      id: id,
      name: (data['name'] ?? '').toString(),
      contact: email.isNotEmpty ? email : phone,
      phone: phone,
      code: (data['code'] ?? '').toString(),
      shopName: (data['shopName'] ?? '').toString(),
      declined: data['status'] == 'declined',
      expiresAt: expires is Timestamp ? expires.toDate() : null,
    );
  }

  bool isExpired([DateTime? now]) =>
      expiresAt != null && !expiresAt!.isAfter(now ?? DateTime.now());

  String get title => name.isNotEmpty ? name : contact;

  /// What the shop sends to the person, by WhatsApp or any other way.
  String get message => '$shopName invites you to deliver its orders. '
      'Open the Local Bazaar Delivery app or $riderAppUrl, sign up as a rider, '
      'then go to Profile > My shops > Enter a code and type: $code';
}

/// Splits what the shop typed into the one field: an email address or a phone.
({String email, String phone}) riderContact(String input) {
  final String value = input.trim();
  return value.contains('@')
      ? (email: value, phone: '')
      : (email: '', phone: value);
}

/// Digits for a wa.me link, or null when the number has no country code we
/// can tell. A bare ten-digit number is taken as Indian.
String? whatsAppNumber(String phone) {
  final String digits = phone.replaceAll(RegExp(r'\D'), '');
  if (phone.trim().startsWith('+')) return digits.isEmpty ? null : digits;
  if (digits.length == 10) return '91$digits';
  if (digits.length == 11 && digits.startsWith('0')) {
    return '91${digits.substring(1)}';
  }
  return null;
}

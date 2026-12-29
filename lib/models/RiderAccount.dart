/// A delivery-app account (`Users/{uid}` with `userType: 'RIDER'`).
class RiderAccount {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String area;
  final String? photoUrl;

  /// Set by a platform admin on the Riders page. Until then the rider can
  /// sign in but sees no open jobs and can't be assigned an order.
  final bool approved;

  const RiderAccount({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.area = '',
    this.photoUrl,
    this.approved = false,
  });

  factory RiderAccount.fromMap(String id, Map<String, dynamic> data) {
    final String name =
        (data['fullname'] ?? data['fullName'] ?? data['name'] ?? '').toString();
    final dynamic onboarding = data['onboarding'];
    return RiderAccount(
      id: id,
      name: name.isEmpty ? 'Rider' : name,
      phone: (data['phone'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      area: onboarding is Map ? (onboarding['areaLabel'] ?? '').toString() : '',
      photoUrl: data['photoUrl']?.toString(),
      approved: data['riderApproved'] == true,
    );
  }
}

/// The riders an order can be given to: approved ones, plus whoever already
/// has it, sorted by name.
List<RiderAccount> assignableRiders(Iterable<RiderAccount> riders,
    {String? assignedRiderId}) {
  return riders.where((r) => r.approved || r.id == assignedRiderId).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

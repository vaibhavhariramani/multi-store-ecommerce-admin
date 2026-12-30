/// A delivery-app account (`Users/{uid}` with `userType: 'RIDER'`).
class RiderAccount {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String area;
  final String? photoUrl;

  /// Set by a platform admin on the Riders page. Until then the rider can
  /// sign in but sees no open jobs, except those of shops they ride for.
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

/// A shop's own riders plus [approved] ones, each once, sorted by name.
List<RiderAccount> mergeRiders(
    Iterable<RiderAccount> own, Iterable<RiderAccount> approved) {
  final Map<String, RiderAccount> byId = {
    for (final RiderAccount r in approved) r.id: r,
    for (final RiderAccount r in own) r.id: r,
  };
  return byId.values.toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// [riders], with whoever already has the order added when they are no longer
/// in the list.
List<RiderAccount> withAssigned(List<RiderAccount> riders,
    {String? id, String? name, String? phone}) {
  if (id == null || id.isEmpty || riders.any((r) => r.id == id)) return riders;
  return [
    RiderAccount(
        id: id,
        name: name == null || name.isEmpty ? 'Rider' : name,
        phone: phone ?? ''),
    ...riders,
  ];
}

/// The two roles this app serves. Admins use the Next.js website.
enum UserRole {
  customer('customer', 'Customer'),
  partner('partner', 'Partner');

  const UserRole(this.wire, this.label);

  /// Backend role name, also the API path segment (`/customer/...`, `/partner/...`).
  final String wire;
  final String label;

  static UserRole? parse(String? s) => values.where((r) => r.wire == s).firstOrNull;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.profileId,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;

  /// `customer_id` or `partner_id` from the auth response.
  final int profileId;

  bool get isPartner => role == UserRole.partner;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;
}

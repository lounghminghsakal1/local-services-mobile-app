import '../../../../core/utils/formatters.dart';
import '../../domain/entities/app_user.dart';

class SessionModel {
  const SessionModel({required this.token, required this.user});

  final String token;
  final AppUser user;

  /// `data` of a signup / login response:
  /// `{token, token_type, user: {id, name, email, role}, customer_id | partner_id}`.
  factory SessionModel.fromJson(Map<String, dynamic> json, UserRole expected) {
    final user = (json['user'] as Map).cast<String, dynamic>();
    final role = UserRole.parse(user['role']?.toString()) ?? expected;
    return SessionModel(
      token: json['token'] as String,
      user: AppUser(
        id: parseInt(user['id']),
        name: (user['name'] ?? '').toString(),
        email: (user['email'] ?? '').toString(),
        role: role,
        profileId: parseInt(json['${role.wire}_id']),
      ),
    );
  }

  static Map<String, dynamic> userToJson(AppUser u) => {
    'id': u.id,
    'name': u.name,
    'email': u.email,
    'role': u.role.wire,
    'profile_id': u.profileId,
  };

  /// Sessions saved before roles existed were always customers.
  static AppUser userFromJson(Map<String, dynamic> j) => AppUser(
    id: parseInt(j['id']),
    name: (j['name'] ?? '').toString(),
    email: (j['email'] ?? '').toString(),
    role: UserRole.parse(j['role']?.toString()) ?? UserRole.customer,
    profileId: parseInt(j['profile_id'] ?? j['customer_id']),
  );
}

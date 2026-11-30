import '../entities/app_user.dart';

abstract interface class AuthRepository {
  Future<AppUser> login({required UserRole role, required String email, required String password});

  /// [latitude] / [longitude] are required for partners.
  Future<AppUser> signup({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    double? latitude,
    double? longitude,
  });

  /// The stored user when a non-expired token exists, else `null`.
  AppUser? restoreSession();

  /// There is no logout endpoint: logging out deletes the token on the device.
  Future<void> logout();
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../addresses/data/repositories/address_repository_impl.dart';
import '../../../addresses/presentation/providers/address_providers.dart';
import '../../../bookings/presentation/providers/booking_providers.dart';
import '../../../partner/data/repositories/partner_repository_impl.dart';
import '../../../partner/presentation/providers/partner_providers.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';

sealed class AuthState {
  const AuthState();
}

/// App start: reading the stored session.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthSignedOut extends AuthState {
  const AuthSignedOut({this.reason});

  /// Shown once on the login screen, e.g. "Your session has expired".
  final String? reason;
}

class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.user, {required this.needsSetup});
  final AppUser user;

  /// First-run setup still to do: a customer needs an address,
  /// a partner needs at least one service.
  final bool needsSetup;

  UserRole get role => user.role;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final sub = ref.read(unauthorizedEventsProvider).stream.listen((_) => _expire());
    ref.onDispose(sub.cancel);
    Future.microtask(_restore);
    return const AuthUnknown();
  }

  Future<void> _restore() async {
    final user = ref.read(authRepositoryProvider).restoreSession();
    if (user == null) {
      await ref.read(authRepositoryProvider).logout();
      state = const AuthSignedOut();
      return;
    }
    state = AuthSignedIn(user, needsSetup: await _needsSetup(user.role));
  }

  Future<void> login(UserRole role, String email, String password) async {
    final user = await ref.read(authRepositoryProvider).login(role: role, email: email, password: password);
    _resetUserData();
    state = AuthSignedIn(user, needsSetup: await _needsSetup(user.role));
  }

  Future<void> signup({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String confirmation,
    double? latitude,
    double? longitude,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .signup(
          role: role,
          name: name,
          email: email,
          password: password,
          passwordConfirmation: confirmation,
          latitude: latitude,
          longitude: longitude,
        );
    _resetUserData();
    // A new account has no address (customer) and no services (partner) yet.
    state = AuthSignedIn(user, needsSetup: true);
  }

  /// Called when first-run setup is finished.
  void setupCompleted() {
    final s = state;
    if (s is AuthSignedIn) state = AuthSignedIn(s.user, needsSetup: false);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    _resetUserData();
    state = const AuthSignedOut();
  }

  Future<void> _expire() async {
    if (state is! AuthSignedIn) return;
    await ref.read(authRepositoryProvider).logout();
    _resetUserData();
    state = const AuthSignedOut(reason: 'Your session has expired. Please log in again.');
  }

  /// Best effort: if the check fails (offline) we let the user in;
  /// the screens ask for the missing piece later.
  Future<bool> _needsSetup(UserRole role) async {
    try {
      const timeout = Duration(seconds: 12);
      return switch (role) {
        UserRole.customer => (await ref.read(addressRepositoryProvider).list().timeout(timeout)).isEmpty,
        UserRole.partner => (await ref.read(partnerRepositoryProvider).services().timeout(timeout)).isEmpty,
      };
    } catch (_) {
      return false;
    }
  }

  void _resetUserData() {
    ref.invalidate(addressesProvider);
    ref.invalidate(bookingsProvider);
    ref.invalidate(previousPartnersProvider);
    ref.invalidate(partnerProfileProvider);
    ref.invalidate(partnerServicesProvider);
    ref.invalidate(pendingOffersProvider);
    ref.invalidate(allOffersProvider);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

final currentUserProvider = Provider<AppUser?>((ref) {
  final s = ref.watch(authControllerProvider);
  return s is AuthSignedIn ? s.user : null;
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/session_storage.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/session_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._storage);

  final AuthRemoteDataSource _remote;
  final SessionStorage _storage;

  @override
  Future<AppUser> login({required UserRole role, required String email, required String password}) async {
    final session = await _remote.login(role, email.trim().toLowerCase(), password);
    await _persist(session);
    return session.user;
  }

  @override
  Future<AppUser> signup({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    double? latitude,
    double? longitude,
  }) async {
    final session = await _remote.signup(
      role: role,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      password: password,
      passwordConfirmation: passwordConfirmation,
      latitude: latitude == null ? null : double.parse(latitude.toStringAsFixed(6)),
      longitude: longitude == null ? null : double.parse(longitude.toStringAsFixed(6)),
    );
    await _persist(session);
    return session.user;
  }

  @override
  AppUser? restoreSession() {
    final user = _storage.user;
    if (_storage.token == null || user == null || _storage.isTokenExpired) return null;
    return SessionModel.userFromJson(user);
  }

  @override
  Future<void> logout() => _storage.clear();

  Future<void> _persist(SessionModel s) => _storage.save(token: s.token, user: SessionModel.userToJson(s.user));
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider), ref.watch(sessionStorageProvider)),
);

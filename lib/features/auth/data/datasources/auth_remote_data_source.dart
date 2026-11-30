import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_user.dart';
import '../models/session_model.dart';

/// Customers and partners have separate auth endpoints; the wrong one gives 401.
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._api);
  final ApiClient _api;

  Future<SessionModel> login(UserRole role, String email, String password) async {
    final data = await _api.post('/${role.wire}/login', data: {'email': email, 'password': password});
    return SessionModel.fromJson((data as Map).cast<String, dynamic>(), role);
  }

  Future<SessionModel> signup({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    double? latitude,
    double? longitude,
  }) async {
    final data = await _api.post(
      '/${role.wire}/signup',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        // Partners must send where they are so they can be matched to nearby jobs.
        if (role == UserRole.partner) ...{'current_lat': latitude, 'current_long': longitude},
      },
    );
    return SessionModel.fromJson((data as Map).cast<String, dynamic>(), role);
  }
}

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(apiClientProvider)),
);

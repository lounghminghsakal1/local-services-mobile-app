import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/storage/session_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.load();

  final session = SessionStorage(const FlutterSecureStorage());
  await session.load();
  final prefs = AppPrefs(await SharedPreferences.getInstance());

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));

  runApp(
    ProviderScope(
      // Errors are shown to the user with a retry button; no silent auto-retry.
      retry: (_, _) => null,
      overrides: [sessionStorageProvider.overrideWithValue(session), appPrefsProvider.overrideWithValue(prefs)],
      child: const CustomerApp(),
    ),
  );
}

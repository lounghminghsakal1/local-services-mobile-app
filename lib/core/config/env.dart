import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime configuration read from the `.env` asset.
abstract final class Env {
  static const _fallbackBaseUrl = 'http://192.168.0.111:3000';

  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // Missing .env: fall back to defaults below.
    }
  }

  /// Backend origin, e.g. `http://localhost:3000` (no trailing slash).
  /// `--dart-define=BASE_URL=...` wins over `.env` (handy for CI or a one-off device run).
  static const _defineBaseUrl = String.fromEnvironment('BASE_URL');

  static String get baseUrl {
    String? value = _defineBaseUrl.isEmpty ? null : _defineBaseUrl;
    if (value == null) {
      try {
        value = dotenv.env['BASE_URL'];
      } catch (_) {
        value = null;
      }
    }
    final url = (value == null || value.trim().isEmpty) ? _fallbackBaseUrl : value.trim();
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  static String get apiBaseUrl => '$baseUrl/api/v1';

  static const appName = 'HomeServe';
  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 20);
}

import 'package:dio/dio.dart';

import '../config/env.dart';

enum FailureKind { network, unauthorized, forbidden, notFound, validation, server, unknown }

/// Every error that reaches the UI is a [Failure] with a message that is safe to show.
class Failure implements Exception {
  const Failure(this.kind, this.message, {this.messages = const [], this.statusCode});

  final FailureKind kind;

  /// One user-facing line (all [messages] joined for validation errors).
  final String message;

  /// The raw `errors` list from the server (validation errors), if any.
  final List<String> messages;
  final int? statusCode;

  bool get isUnauthorized => kind == FailureKind.unauthorized;
  bool get isNotFound => kind == FailureKind.notFound;

  static Failure from(Object error) {
    if (error is Failure) return error;
    if (error is DioException) return Failure.fromDio(error);
    return const Failure(FailureKind.unknown, 'Something went wrong, try again');
  }

  factory Failure.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return Failure(
          FailureKind.network,
          'The server at ${Env.baseUrl} is taking too long to respond. Check that your phone and the server are on the same network.',
        );
      case DioExceptionType.connectionError:
        return Failure(
          FailureKind.network,
          "Can't reach the server at ${Env.baseUrl}. Check that it is running and that your phone can reach that address.",
        );
      case DioExceptionType.cancel:
        return const Failure(FailureKind.unknown, 'Request cancelled');
      default:
        break;
    }

    final code = e.response?.statusCode;
    final errors = _readErrors(e.response?.data);

    if (code == null) {
      return Failure(
          FailureKind.network,
          "Can't reach the server at ${Env.baseUrl}. Check that it is running and that your phone can reach that address.",
        );
    }
    if (code == 401) {
      return Failure(
        FailureKind.unauthorized,
        errors.isNotEmpty ? errors.join('\n') : 'Your session has expired. Please log in again.',
        messages: errors,
        statusCode: code,
      );
    }
    if (code == 403) {
      return Failure(
        FailureKind.forbidden,
        errors.isNotEmpty ? errors.join('\n') : "You don't have access to this.",
        messages: errors,
        statusCode: code,
      );
    }
    if (code == 404) {
      // The server text here is technical; show a friendly line instead.
      return Failure(FailureKind.notFound, "We couldn't find that. It may have been removed.", statusCode: code);
    }
    if (code == 422 || code == 400) {
      return Failure(
        FailureKind.validation,
        errors.isNotEmpty ? errors.join('\n') : 'Please check the details and try again.',
        messages: errors,
        statusCode: code,
      );
    }
    if (code >= 500) {
      return Failure(FailureKind.server, 'Something went wrong, try again', statusCode: code);
    }
    return Failure(
      FailureKind.unknown,
      errors.isNotEmpty ? errors.join('\n') : 'Something went wrong, try again',
      messages: errors,
      statusCode: code,
    );
  }

  /// `errors` is a string or an array of strings.
  static List<String> _readErrors(dynamic body) {
    if (body is! Map) return const [];
    final errors = body['errors'];
    if (errors is String && errors.trim().isNotEmpty) return [errors.trim()];
    if (errors is List) {
      return errors.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    return const [];
  }

  /// Splits validation messages by field. Rails messages start with the humanised
  /// field name ("Door no can't be blank"), so match on the longest prefix first.
  /// [fields] maps a field key to its human prefix, e.g. `{'door_no': 'Door no'}`.
  /// Messages that match no field are returned under the `''` key.
  Map<String, String> fieldErrors(Map<String, String> fields) {
    final entries = fields.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length));
    final result = <String, List<String>>{};
    for (final msg in messages) {
      final match = entries.where((f) => msg.startsWith('${f.value} ')).firstOrNull;
      result.putIfAbsent(match?.key ?? '', () => []).add(msg);
    }
    return result.map((k, v) => MapEntry(k, v.join('\n')));
  }

  @override
  String toString() => message;
}

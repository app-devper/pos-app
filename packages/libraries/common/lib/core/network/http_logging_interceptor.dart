// Dart imports:
import 'dart:async';

// Package imports:
import 'package:http/http.dart';

// Project imports:
import 'package:common/core/log/logger.dart';
import 'interceptor.dart';

/// Logs each call's method, address, status and body size.
///
/// Never headers or bodies: they carry the access token, sign-in passwords
/// and customers' data, and a debug log ends up in consoles, logcat and bug
/// reports.
class HttpLoggingInterceptor implements Interceptor {
  @override
  FutureOr<Request> onRequest(Request request) {
    log.info('--> ${request.method} ${request.url} '
        '(${request.bodyBytes.length}-byte body)');
    return request;
  }

  @override
  FutureOr<Response> onResponse(Response response) {
    final request = response.request;
    final call = request == null ? '' : ' ${request.method} ${request.url}';
    log.info('<-- ${response.statusCode}$call '
        '(${response.bodyBytes.length}-byte body)');
    return response;
  }
}

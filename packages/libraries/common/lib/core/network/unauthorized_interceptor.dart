import 'dart:async';

import 'package:http/http.dart';

import 'interceptor.dart';

class UnauthorizedInterceptor implements Interceptor {
  final Future<void> Function() _onUnauthorized;
  final List<String> _excludedPaths;

  /// Whether a refused request was sent by the session signed in now. A late
  /// 401 for an earlier session must not sign the next user out.
  final bool Function(BaseRequest request)? _isCurrentSession;
  bool _isHandling = false;

  UnauthorizedInterceptor({
    required Future<void> Function() onUnauthorized,
    List<String> excludedPaths = const ["/auth/login", "/auth/exchange"],
    bool Function(BaseRequest request)? isCurrentSession,
  })  : _onUnauthorized = onUnauthorized,
        _excludedPaths = excludedPaths,
        _isCurrentSession = isCurrentSession;

  @override
  FutureOr<Request> onRequest(Request request) => request;

  @override
  FutureOr<Response> onResponse(Response response) async {
    if (response.statusCode != 401) {
      return response;
    }
    final request = response.request;
    final path = request?.url.path ?? "";
    if (_excludedPaths.any(path.endsWith)) {
      return response;
    }
    if (request != null && _isCurrentSession?.call(request) == false) {
      return response;
    }
    if (_isHandling) {
      return response;
    }
    _isHandling = true;
    try {
      await _onUnauthorized();
    } finally {
      _isHandling = false;
    }
    return response;
  }
}

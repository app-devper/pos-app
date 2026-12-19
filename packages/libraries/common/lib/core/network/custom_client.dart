// Dart imports:
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

// Package imports:
import 'package:http/http.dart';

// Project imports:
import 'interceptor.dart';

class CustomClient implements Client {
  /// A till on a dead network must fail and say so, not spin. How long a
  /// call waits for its response to start depends on what it is: a read is
  /// cheap to retry; a write may still be committing (retrying it can record
  /// it twice), so it gets longer; an upload's wait includes sending the file.
  /// Once a response starts, its body may pause for at most [readTimeout] at
  /// a time, however long the whole body takes.
  static const defaultReadTimeout = Duration(seconds: 30);
  static const defaultWriteTimeout = Duration(minutes: 2);
  static const defaultUploadTimeout = Duration(minutes: 5);

  final List<Interceptor> _interceptors = [];
  final Duration readTimeout;
  final Duration writeTimeout;
  final Duration uploadTimeout;
  late Client _inner;

  CustomClient({
    Client? inner,
    this.readTimeout = defaultReadTimeout,
    this.writeTimeout = defaultWriteTimeout,
    this.uploadTimeout = defaultUploadTimeout,
  }) {
    _inner = inner ?? Client();
  }

  void addInterceptor(Interceptor interceptor) {
    _interceptors.add(interceptor);
  }

  void clearInterceptor() {
    _interceptors.clear();
  }

  @override
  Future<Response> head(Uri url, {Map<String, String>? headers}) => _sendUnstreamed('HEAD', url, headers);

  @override
  Future<Response> get(Uri url, {Map<String, String>? headers}) => _sendUnstreamed('GET', url, headers);

  @override
  Future<Response> post(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) => _sendUnstreamed('POST', url, headers, body, encoding);

  @override
  Future<Response> put(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) => _sendUnstreamed('PUT', url, headers, body, encoding);

  @override
  Future<Response> patch(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) => _sendUnstreamed('PATCH', url, headers, body, encoding);

  @override
  Future<Response> delete(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) => _sendUnstreamed('DELETE', url, headers, body, encoding);

  @override
  Future<String> read(Uri url, {Map<String, String>? headers}) async {
    final response = await get(url, headers: headers);
    _checkResponseSuccess(url, response);
    return response.body;
  }

  @override
  Future<Uint8List> readBytes(Uri url, {Map<String, String>? headers}) async {
    final response = await get(url, headers: headers);
    _checkResponseSuccess(url, response);
    return response.bodyBytes;
  }

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final response = await _attemptRequest(request, isStream: true);
    return response as StreamedResponse;
  }

  /// Sends a request the interceptors would otherwise never see.
  ///
  /// [send] hands back a stream, so there is nothing for an interceptor to read
  /// without draining it first. Callers that want the whole response anyway —
  /// a multipart upload, say — should use this: it drains the stream and runs
  /// the response interceptors, so a 401 here logs the user out the way it does
  /// on every other call.
  ///
  /// Request interceptors are skipped on purpose. [Interceptor.onRequest] takes
  /// a [Request], and the requests that need this method are the ones that are
  /// not — a [MultipartRequest] has no single body to hand over.
  Future<Response> sendUnary(BaseRequest request) async {
    final response = await _attemptRequest(request) as Response;
    return _interceptResponse(response);
  }

  /// Sends a non-streaming [Request] and returns a non-streaming [Response].
  Future<Response> _sendUnstreamed(String method, Uri url, Map<String, String>? headers, [body, Encoding? encoding]) async {
    var request = Request(method, url);
    if (headers != null) request.headers.addAll(headers);
    if (encoding != null) request.encoding = encoding;
    if (body != null) {
      if (body is String) {
        request.body = body;
      } else if (body is List) {
        request.bodyBytes = body.cast<int>();
      } else if (body is Map) {
        request.bodyFields = body.cast<String, String>();
      } else {
        throw ArgumentError('Invalid request body "$body".');
      }
    }

    request = await _interceptRequest(request);
    final response = await _attemptRequest(request);
    return await _interceptResponse(response as Response);
  }

  /// Sends [request], giving up when its response does not start in time or
  /// its body pauses for longer than [readTimeout]. A timed-out body stops
  /// being read. A streamed response is the caller's to read, so only its
  /// start is timed here.
  Future<BaseResponse> _attemptRequest(BaseRequest request, {bool isStream = false}) async {
    final streamed = await _inner.send(request).timeout(_startTimeout(request));
    if (isStream) return streamed;
    final bytes = await ByteStream(streamed.stream.timeout(readTimeout)).toBytes();
    return Response.bytes(
      bytes,
      streamed.statusCode,
      request: streamed.request,
      headers: streamed.headers,
      isRedirect: streamed.isRedirect,
      persistentConnection: streamed.persistentConnection,
      reasonPhrase: streamed.reasonPhrase,
    );
  }

  Duration _startTimeout(BaseRequest request) {
    if (request is MultipartRequest) return uploadTimeout;
    return _reads.contains(request.method) ? readTimeout : writeTimeout;
  }

  static const _reads = {'GET', 'HEAD'};

  /// Throws an error if [response] is not successful.
  void _checkResponseSuccess(Uri url, Response response) {
    if (response.statusCode < 400) return;
    var message = 'Request to $url failed with status ${response.statusCode}';
    if (response.reasonPhrase != null) {
      message = '$message: ${response.reasonPhrase}';
    }
    throw ClientException('$message.', url);
  }

  Future<Request> _interceptRequest(Request req) async {
    final body = req.body;
    for (final i in _interceptors) {
      req = await i.onRequest(req);
    }
    assert(
      body == req.body,
      'Interceptors should not transform the body of the request'
      'Use Request converter instead',
    );
    return req;
  }

  Future<Response> _interceptResponse(Response res) async {
    final body = res.body;
    for (final i in _interceptors) {
      res = await i.onResponse(res);
    }
    assert(
      body == res.body,
      'Interceptors should not transform the body of the response'
      'Use Response converter instead',
    );
    return res;
  }

  @override
  void close() {
    _inner.close();
  }
}

import 'package:common/core/log/logger.dart';
import 'package:common/core/network/http_logging_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';

void main() {
  late List<String> lines;

  setUp(() {
    lines = [];
    final previous = Logger.root.level;
    Logger.root.level = Level.ALL;
    final sub = log.onRecord.listen((rec) => lines.add(rec.message));
    addTearDown(() {
      sub.cancel();
      Logger.root.level = previous;
    });
  });

  test('a sign-in is logged without its token or password', () async {
    final interceptor = HttpLoggingInterceptor();
    final request = http.Request('POST', Uri.parse('https://api.test/auth/login'))
      ..headers['Authorization'] = 'Bearer secret-token'
      ..body = '{"username":"cashier","password":"hunter2"}';

    await interceptor.onRequest(request);
    await interceptor.onResponse(http.Response(
      '{"accessToken":"issued-token"}',
      200,
      request: request,
      headers: {'set-cookie': 'session=abc'},
    ));

    final logged = lines.join('\n');
    expect(logged, contains('POST https://api.test/auth/login'));
    expect(logged, contains('200'));
    for (final secret in ['secret-token', 'hunter2', 'issued-token', 'session=abc']) {
      expect(logged, isNot(contains(secret)), reason: '$secret was logged');
    }
  });

  test('a response with no request is still logged', () async {
    await HttpLoggingInterceptor().onResponse(http.Response('{}', 500));

    expect(lines.join('\n'), contains('500'));
  });
}

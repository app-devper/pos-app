// Package imports:
import 'package:common/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:um/data/datasource/session/app_session.dart';

AppSession _session() => AppSession(AppConfig(
    apiUrl: 'http://um.test',
    logo: '',
    name: '',
    system: 'POS',
    home: ''));

void main() {
  // An app keeps what one sign-in loaded (its products, its open sale); it
  // must hear that the session ended however it ended: sign-out, a 401, or
  // a new sign-in replacing it.
  test('ending the session says so, at once', () {
    final session = _session()
      ..setClientId('C1')
      ..setAccessToken('token');
    var ended = 0;
    session.ended.listen((_) => ended++);

    session.clear();

    expect(ended, 1);
    expect(session.getClientId(), '');
    expect(session.getAccessToken(), '');
  });
}

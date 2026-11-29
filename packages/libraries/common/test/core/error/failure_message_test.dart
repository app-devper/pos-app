// What a user reads of a failure: its message, and a server's error code
// when there is one (a support desk can look it up). The app's own generic
// codes (INVALID, NETWORK_ERROR, …) tell a cashier nothing and are left off.

import 'package:common/core/error/exception.dart';
import 'package:common/core/error/failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a form left empty says so, with no code', () {
    final message = toFailure(
            const ValidationException(message: 'กรุณากรอกชื่อผู้ใช้และรหัสผ่าน'))
        .getMessage();

    expect(message, 'กรุณากรอกชื่อผู้ใช้และรหัสผ่าน');
  });

  test('an unreachable server says so, with no code', () {
    final message =
        toFailure(const NetworkException(message: 'offline')).getMessage();

    expect(message, isNot(contains('[')));
  });

  for (final code in ['UM-401-004', 'SY_CONFLICT_003', 'POS-500-001']) {
    test('a server code ($code) is kept, for support', () {
      final message = Failure(errorCode: code, error: 'ข้อความ').getMessage();

      expect(message, 'ข้อความ [$code]');
    });
  }

  for (final code in ['INVALID', 'UNAUTHORIZED', 'NETWORK_ERROR', '']) {
    test('the app\'s own code "$code" is left off', () {
      final message = Failure(errorCode: code, error: 'ข้อความ').getMessage();

      expect(message, 'ข้อความ');
    });
  }
}

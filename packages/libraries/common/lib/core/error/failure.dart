import 'dart:async';

import 'package:http/http.dart' as http;

import 'exception.dart';

class Failure {
  final String error;
  final String errorCode;

  const Failure({
    required this.errorCode,
    required this.error,
  });

  /// What a user reads: the message, and a server's error code after it
  /// when there is one (servers number theirs, e.g. `UM-401-004`), for a
  /// support desk to look up. The app's own generic codes (`INVALID`,
  /// `NETWORK_ERROR`, …) say nothing a user can act on and are left off.
  String getMessage() {
    if (!_serverCode.hasMatch(errorCode)) return error;
    return "$error [$errorCode]";
  }

  static final _serverCode = RegExp(r'[0-9]');
}

const _networkErrorMessage = "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่";

Failure toFailure(Object e) {
  return switch (e) {
    Failure() => e,
    AuthException() =>
      Failure(errorCode: e.code, error: "เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่"),
    WrongCredentialsException() =>
      Failure(errorCode: e.code, error: "ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง"),
    ForbiddenException() =>
      Failure(errorCode: e.code, error: "ไม่มีสิทธิ์ใช้งานส่วนนี้"),
    NotFoundException() =>
      Failure(errorCode: e.code, error: "ไม่พบข้อมูลที่ต้องการ"),
    NetworkException() =>
      Failure(errorCode: e.code, error: _networkErrorMessage),
    ServerException() =>
      Failure(errorCode: e.code, error: "ระบบขัดข้อง กรุณาลองใหม่ภายหลัง"),
    ValidationException() => Failure(errorCode: e.code, error: e.message),
    ConflictException() => Failure(errorCode: e.code, error: e.message),
    UnknownHttpException() => Failure(errorCode: e.code, error: e.message),
    PasskeyException() => Failure(errorCode: e.code, error: e.message),
    http.ClientException() =>
      const Failure(errorCode: "NETWORK_ERROR", error: _networkErrorMessage),
    TimeoutException() =>
      const Failure(errorCode: "NETWORK_ERROR", error: _networkErrorMessage),
    _ => Failure(errorCode: "UNKNOWN", error: e.toString()),
  };
}

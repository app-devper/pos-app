import 'package:common/core/form/form_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('required', () {
    for (final blank in <String?>[null, '', '   ']) {
      test('fails for ${blank == null ? 'null' : "'$blank'"}', () {
        expect(FormValidators.required(blank, 'ชื่อ'), 'กรุณากรอกชื่อ');
      });
    }
    test('passes for text with spaces around it', () {
      expect(FormValidators.required(' a ', 'ชื่อ'), isNull);
    });
  });

  group('money', () {
    String? check(String? v, {bool allowZero = false}) =>
        FormValidators.money(v, label: 'ราคา', allowZero: allowZero);

    test('blank gives the required message', () {
      expect(check(null), 'กรุณากรอกราคา');
      expect(check('  '), 'กรุณากรอกราคา');
    });
    test('accepts positive numbers, trimmed', () {
      expect(check('10'), isNull);
      expect(check(' 0.5 '), isNull);
    });
    test('refuses zero unless allowed', () {
      expect(check('0'), isNotNull);
      expect(check('0', allowZero: true), isNull);
    });
    test('refuses negatives, even with allowZero', () {
      expect(check('-1'), isNotNull);
      expect(check('-1', allowZero: true), isNotNull);
    });
    test('refuses text, infinity and NaN', () {
      expect(check('abc'), isNotNull);
      expect(check('1.2.3'), isNotNull);
      expect(check('Infinity'), isNotNull);
      expect(check('NaN'), isNotNull);
    });
  });

  group('wholeNumber', () {
    String? check(String? v, {int min = 0, int? max}) =>
        FormValidators.wholeNumber(v, label: 'จำนวน', min: min, max: max);

    test('blank gives the required message', () {
      expect(check(''), 'กรุณากรอกจำนวน');
    });
    test('accepts integers within the range', () {
      expect(check('0'), isNull);
      expect(check(' 5 ', max: 5), isNull);
    });
    test('refuses decimals and text', () {
      expect(check('1.5'), isNotNull);
      expect(check('x'), isNotNull);
    });
    test('refuses below min and above max', () {
      expect(check('-1'), isNotNull);
      expect(check('2', min: 3), isNotNull);
      expect(check('6', max: 5), isNotNull);
    });
  });

  group('optionalPhone', () {
    test('blank is fine', () {
      expect(FormValidators.optionalPhone(null), isNull);
      expect(FormValidators.optionalPhone('  '), isNull);
    });
    test('9 to 15 digits, ignoring dashes, spaces and brackets', () {
      expect(FormValidators.optionalPhone('081-234-5678'), isNull);
      expect(FormValidators.optionalPhone('02 123 4567'), isNull);
      expect(FormValidators.optionalPhone('021234567'), isNull);
      expect(FormValidators.optionalPhone('(02) 123-4567'), isNull);
    });
    test('accepts a leading plus', () {
      expect(FormValidators.optionalPhone('+66812345678'), isNull);
      expect(FormValidators.optionalPhone('+1 (415) 555-0100'), isNull);
    });
    test('refuses wrong length and non-digits', () {
      expect(FormValidators.optionalPhone('12'), isNotNull);
      expect(FormValidators.optionalPhone('12345678'), isNotNull);
      expect(FormValidators.optionalPhone('1234567890123456'), isNotNull);
      expect(FormValidators.optionalPhone('abc'), isNotNull);
      expect(FormValidators.optionalPhone('08123abc78'), isNotNull);
      expect(FormValidators.optionalPhone('081+2345678'), isNotNull);
    });
  });

  group('optionalMoney', () {
    String? check(String? v) =>
        FormValidators.optionalMoney(v, label: 'ราคาทุน');

    test('blank is fine', () {
      expect(check(null), isNull);
      expect(check('  '), isNull);
    });
    test('accepts zero and positive numbers', () {
      expect(check('0'), isNull);
      expect(check(' 12.5 '), isNull);
    });
    test('refuses negatives, text, infinity and NaN', () {
      expect(check('-1'), 'ราคาทุนต้องไม่ติดลบ');
      expect(check('abc'), 'ราคาทุนต้องเป็นตัวเลข');
      expect(check('Infinity'), isNotNull);
      expect(check('NaN'), isNotNull);
    });
  });

  group('optionalEmail', () {
    test('blank is fine', () {
      expect(FormValidators.optionalEmail(''), isNull);
      expect(FormValidators.optionalEmail(null), isNull);
    });
    test('accepts an address, trimmed', () {
      expect(FormValidators.optionalEmail(' a@b.co '), isNull);
    });
    test('refuses a malformed address', () {
      expect(FormValidators.optionalEmail('a@b'), isNotNull);
      expect(FormValidators.optionalEmail('a b@c.com'), isNotNull);
      expect(FormValidators.optionalEmail('abc'), isNotNull);
    });
  });

  group('password', () {
    test('needs at least 6 characters', () {
      expect(FormValidators.password(null), isNotNull);
      expect(FormValidators.password('12345'), isNotNull);
      expect(FormValidators.password('123456'), isNull);
    });
  });

  group('matches', () {
    test('passes when equal, else gives the message', () {
      expect(FormValidators.matches('a', 'a', 'ไม่ตรงกัน'), isNull);
      expect(FormValidators.matches('a', 'b', 'ไม่ตรงกัน'), 'ไม่ตรงกัน');
      expect(FormValidators.matches(null, 'b', 'ไม่ตรงกัน'), 'ไม่ตรงกัน');
    });
  });
}

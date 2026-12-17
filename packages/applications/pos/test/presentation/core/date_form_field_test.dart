// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/core/core_widget.dart';
import 'package:pos/presentation/core/date_form_field.dart';

String? _validate(String text) => DateFormField.validate(text, 'วันหมดอายุ');

void main() {
  test('29 February of a common year is refused, not moved to 1 March', () {
    // Act
    final typed = DateFormatter().formatEditUpdate(
      const TextEditingValue(text: '29/02/202'),
      const TextEditingValue(text: '29/02/2027'),
    );

    // Assert
    expect(typed.text, '29/02/2027');
    expect(_validate(typed.text), 'รูปแบบวันที่ไม่ถูกต้อง');
    expect(_validate('29/02/2028'), isNull);
  });

  test('a year the calendar does not offer is refused', () {
    expect(_validate('31/12/1999'), 'โปรดระบุปีตั้งแต่ ค.ศ. 2000');
    expect(_validate('01/01/2000'), isNull);
    expect(_validate('01/01/2570'), 'โปรดระบุปีเป็น ค.ศ.');
  });
}

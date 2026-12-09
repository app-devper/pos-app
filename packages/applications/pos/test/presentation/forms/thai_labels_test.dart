// The shop profile and the bill's customer dialog speak Thai, as every
// other form does: no English labels or buttons left in them.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _english = [
  '"Name*"', '"Address*"', '"Phone"', '"Tax Id"', '"Input Customer"',
  "'Cancel'", "'Confirm'",
];

void main() {
  for (final path in [
    'lib/presentation/supplier/info/supplier_info_page.dart',
    'lib/presentation/order/detail/order_detail_page.dart',
  ]) {
    test('$path has no English labels', () {
      final source = File(path).readAsStringSync();
      for (final label in _english) {
        expect(source.contains(label), isFalse, reason: label);
      }
    });
  }
}

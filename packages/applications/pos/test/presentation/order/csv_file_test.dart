import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/presentation/order/core/export_csv.dart';

void main() {
  test('an exported file holds every row as written', () {
    // Arrange
    const csv = 'No.,Name\r\n1,ยา #5 ลด 50%\r\n2,วิตามิน';

    // Act
    final bytes = ExportCsv.fileBytes(csv);

    // Assert: Excel reads Thai only behind a UTF-8 byte order mark.
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    expect(utf8.decode(bytes.sublist(3)), csv);
  });
}

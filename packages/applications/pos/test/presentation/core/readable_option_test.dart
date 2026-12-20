// The options of the app's plain dropdowns have text of their own: Flutter
// web writes a menu item's label only as an aria-label, which Maestro and
// some screen readers on the web do not read as text.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/core/readable_option.dart';
import '../../support/readable_options.dart';

void main() {
  testWidgets('each option of an open dropdown has a text node of its own',
      (tester) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'การแสดงข้อมูลสินค้า'),
          items: [
            readableOption('a', 'แสดงหน้าร้าน'),
            readableOption('b', 'ไม่แสดงหน้าร้าน'),
          ],
          onChanged: (_) {},
        ),
      ),
    ));

    // Act
    await tester.tap(find.text('การแสดงข้อมูลสินค้า'));
    await tester.pumpAndSettle();

    // Assert
    for (final name in ['แสดงหน้าร้าน', 'ไม่แสดงหน้าร้าน']) {
      expect(hasReadableOption(tester, name), isTrue,
          reason: 'no node reads "$name" alone');
    }
    semantics.dispose();
  });
}

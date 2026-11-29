// The lot quantity edit: Thai labels, a star only on what can be edited, a
// whole-number quantity, and the shared width and keyboard behaviour.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/product/lot_edit/product_lot_edit_page.dart';
import 'package:pos/presentation/product/lot_edit/product_lot_edit_view_model.dart';
import '../../support/form_harness.dart';
import '../product/lot_edit/product_lot_edit_view_model_test.dart' as lots;

late lots.FakeProductRepository _repo;

Future<void> _pump(WidgetTester tester, {double textScale = 1}) async {
  _repo = lots.FakeProductRepository();
  sl.registerFactory(() => ProductLotEditViewModel(productRepo: _repo));
  await tester.pumpWidget(formPageApp(
      ProductLotEditPage(productLot: lots.lot('l1', quantity: 10)),
      textScale: textScale));
  await settleForm(tester);
}

void main() {
  tearDown(() async => sl.reset());

  testWidgets('labels are Thai and only the quantity is starred',
      (tester) async {
    // Arrange / Act
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);

    // Assert
    for (final label in [
      'ชื่อสินค้า',
      'ราคาทุน',
      'จำนวน*',
      'เลขล็อต',
      'วันหมดอายุ'
    ]) {
      expect(formField(label), findsOneWidget, reason: label);
    }
    expect(find.textContaining('Cost Price'), findsNothing);
    expect(find.textContaining('Expire Date'), findsNothing);
  });

  testWidgets('a quantity of letters is filtered and a blank one is refused',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);

    // Act / Assert: filtered
    await enterField(tester, 'จำนวน*', 'x7y');
    expect(tester.widget<TextField>(formField('จำนวน*')).controller!.text, '7');

    // Act: blank
    await enterField(tester, 'จำนวน*', '');
    await tapFormAction(tester, 'บันทึก');

    // Assert
    expect(find.text('กรุณากรอกจำนวน'), findsOneWidget);
    expect(_repo.calls.where((c) => c.startsWith('quantity')), isEmpty);
  });

  testWidgets('a valid quantity is sent', (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);

    // Act
    await enterField(tester, 'จำนวน*', '0');
    await tapFormAction(tester, 'บันทึก');

    // Assert
    expect(_repo.calls, contains('quantity:l1=0'));
  });

  testWidgets('no overflow on a phone with the keyboard up and large text',
      (tester) async {
    // Arrange
    useKeyboardPhone(tester);

    // Act
    await _pump(tester, textScale: 1.3);
    await enterField(tester, 'จำนวน*', '5');

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a wide screen the form is at most 640 px wide',
      (tester) async {
    // Arrange / Act
    useViewport(tester, const Size(1400, 900));
    await _pump(tester);

    // Assert
    expect(tester.getSize(formField('จำนวน*')).width, lessThanOrEqualTo(640));
  });
}

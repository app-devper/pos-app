// A second unit for a product: a box of 10 is added on the หน่วยนับ tab
// with its own selling price, given stock of its own, and sold by its
// barcode; the box's stock goes down and the pieces' does not (pos-api
// keeps each unit's stock apart and converts none). The main unit's form
// does not let its name be typed over. Run with tools/e2e/run.sh
// <local|hosted> units_test.dart.
//
// Everything touched is the run's own product and the kept "E2E
// supplier", so the hosted target runs all of it. The bill it records is
// cancelled at clean-up, before the product is deleted.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/core/core.dart';
import 'support/api/order_api.dart';
import 'support/api/product_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/env.dart';
import 'support/fixtures.dart';
import 'support/robots/cart_robot.dart';
import 'support/robots/product_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/robots/stock_lot_robot.dart';
import 'support/robots/unit_robot.dart';
import 'support/run_data.dart';

const _box = 'กล่อง';
const _boxPrice = 240.0;

final _product = RunData.name('unit product');
final _boxBarcode = RunData.barcode(12);
final _boxLot = 'X${_lastChars(E2EEnv.runId.replaceAll('-', ''), 19)}';
final _bills = BillLedger(_product);

void main() {
  initE2E();

  setUpAll(() {
    // Queued first, so it runs last: after the bill is cancelled.
    deleteProductAfterFile(_product);
    Cleanup.add('bills of "$_product"', _bills.cancelAll);
  });

  testWidgets('a box of 10 is added with its price, stocked and sold',
      (tester) async {
    // Arrange: 10 pieces
    final shell = await _signedInShell(tester);
    final stocked =
        await stockProduct(shell, what: 'unit product', barcodeNumber: 11);
    final products = ProductRobot(shell);
    await products.open(_product);
    await products.openTab('หน่วยนับ');
    final units = UnitRobot(products);

    // Assert: the main unit keeps its name
    await units.openForm(stocked.unit);
    expect(units.canType('ชื่อหน่วยนับ'), isFalse);
    expect(units.canType('ขนาดบรรจุ'), isFalse);
    await shell.closeDialog();

    // Act: a box of 10, sold at 240
    await units.add(
        name: _box,
        size: 10,
        cost: 90,
        price: _boxPrice,
        barcode: _boxBarcode);

    // Assert: pos-api holds the box and its price
    final product = (await productsNamed(_product)).single;
    final box = product.units.singleWhere((u) => u.unit == _box);
    expect(box.size, 10);
    expect(
        [
          for (final p in product.getProductPricesUnit(box.id))
            '${p.customerType} ${p.price}'
        ],
        ['$customerTypeGeneral $_boxPrice']);

    // Act: 2 boxes of stock
    await products.openTab('สต็อก');
    await StockLotRobot(products).addLot(
        quantity: 2, lot: _boxLot, expiry: _expiryInTwoYears(), unit: _box);

    // Act: one box sold by its barcode
    final cart = CartRobot(shell);
    await cart.open();
    await cart.addByBarcode(_boxBarcode);
    expect(cart.lineShows(_product, '฿240.00'), findsOneWidget);
    final before = await _bills.beforeSale();
    await cart.openPayment();
    await cart.submitPayment();
    await cart.expectSold();
    await _bills.recordNew(before);

    // Assert: the box's stock went down, the pieces' did not
    final after = (await productsNamed(_product)).single;
    expect(after.getQuantityByUnit(box.id), 1);
    final pieces = after.units.singleWhere((u) => u.unit == stocked.unit);
    expect(after.getQuantityByUnit(pieces.id), stocked.quantity);
  }, timeout: e2eTestTimeout);
}

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

/// Two years from today, as the lot form takes it: DD/MM/YYYY.
String _expiryInTwoYears() {
  final now = DateTime.now();
  final day = DateTime(now.year + 2, now.month, now.day);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(day.day)}/${two(day.month)}/${day.year}';
}

String _lastChars(String text, int count) =>
    text.length <= count ? text : text.substring(text.length - count);

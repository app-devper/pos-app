// A cart line marked ขายเกินสต็อก sells beyond what is on hand and the
// customer is owed the rest: the next stock to come in pays it off first
// (pos-api ADR-0002). A line not marked sells what no stock covers as
// ขายก่อน instead, which incoming stock leaves alone and a user clears by
// hand (ADR-0003). Run with tools/e2e/run.sh <local|hosted> oversell_test.dart.
//
// Everything touched is the run's own product and its two bills; both are
// cancelled at clean-up, before the product is deleted, so the hosted
// target runs all of it.
//
// On hand (the stock tab's total), and what is owed or sold first:
//   10 (received lot L) → sale of 12, oversell allowed → 0, 2 owed
//      → +5 by adjustment → 3, nothing owed (the bill's เกิน 2 is gone)
//      → sale of 5, not allowed → 0, ขายก่อน 2 → +5 by adjustment → 5,
//      ขายก่อน still 2 → cleared → no ขายก่อน

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'support/api/order_api.dart';
import 'support/api/product_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/fixtures.dart';
import 'support/robots/cart_robot.dart';
import 'support/robots/order_robot.dart';
import 'support/robots/product_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/run_data.dart';

const _note = 'E2E oversell';

final _product = RunData.name('oversell product');
final _bills = BillLedger(_product);

void main() {
  initE2E();

  setUpAll(() {
    debugPrint('E2E: this file records 2 bills and cancels both at '
        'clean-up; they stay listed in รายการขาย today, marked ยกเลิกแล้ว');
    // Queued first, so it runs last: after both bills are cancelled.
    deleteProductAfterFile(_product);
    Cleanup.add('bills of "$_product"', _bills.cancelAll);
  });

  testWidgets(
      'an oversold line is paid off by the next stock in; a line sold '
      'first is not, and is cleared by hand', (tester) async {
    // Arrange: 10 received under lot L
    final shell = await _signedInShell(tester);
    final stocked =
        await stockProduct(shell, what: 'oversell product', barcodeNumber: 15);
    final unit = stocked.unit;
    final cart = CartRobot(shell);
    final products = ProductRobot(shell);

    // Act: 12 sold, beyond stock allowed
    final oversold = await _sell(cart, stocked, 12, oversell: true);

    // Assert: the lot gave all it had and owes the bill 2
    await _openStockTab(products);
    expect(products.stockTotal(0, unit), findsOneWidget);
    await products.openTab('ข้อมูลทั่วไป');
    expect(products.soldFirstRow, findsNothing,
        reason: 'an oversold line is owed, not sold first');
    final orders = OrderRobot(shell);
    await _expectBillLine(orders, oversold, 'เกิน 2', shown: true);

    // Act: 5 come in
    await _openStockTab(products);
    await products.adjust(
        lot: stocked.lot, onHand: 0, increase: true, quantity: 5, note: _note);

    // Assert: 2 of them paid off the bill's debt
    expect(products.stockTotal(3, unit), findsOneWidget);
    await _expectBillLine(orders, oversold, 'เกิน 2', shown: false);

    // Act: 5 sold with 3 on hand, beyond stock not allowed
    await _sell(cart, stocked, 5, oversell: false);

    // Assert: the lot gave its 3, the other 2 were sold first
    await _openStockTab(products);
    expect(products.stockTotal(0, unit), findsOneWidget);
    await products.openTab('ข้อมูลทั่วไป');
    expect(products.soldFirst(2), findsOneWidget);

    // Act: 5 come in
    await products.openTab('สต็อก');
    await products.adjust(
        lot: stocked.lot, onHand: 0, increase: true, quantity: 5, note: _note);

    // Assert: sold first is not paid off by incoming stock
    expect(products.stockTotal(5, unit), findsOneWidget);
    await products.openList();
    await products.open(_product);
    await products.openTab('ข้อมูลทั่วไป');
    expect(products.soldFirst(2), findsOneWidget);

    // Act
    await products.clearSoldFirst(
        question: 'ยืนยันการล้างค่าขายก่อน 2 ของ $_product');

    // Assert
    expect(products.soldFirstRow, findsNothing);
    final after = await productsNamed(_product);
    expect(after.single.soldFirst, 0, reason: 'pos-api cleared it');
  }, timeout: e2eTestTimeout);
}

/// Sells [quantity] of [stocked], scanned, for cash, the line marked
/// ขายเกินสต็อก when [oversell]; returns the bill recorded.
Future<Bill> _sell(CartRobot cart, StockedProduct stocked, int quantity,
    {required bool oversell}) async {
  await cart.open();
  await cart.addByBarcode(stocked.barcode);
  await cart.setQuantity(_product, quantity);
  if (oversell) await cart.allowOversell(_product, unit: stocked.unit);
  final before = await _bills.beforeSale();
  await cart.pay();
  return _bills.recordNew(before);
}

/// The run's product's สต็อก tab, opened afresh from the list.
Future<void> _openStockTab(ProductRobot products) async {
  await products.openList();
  await products.open(_product);
  await products.openTab('สต็อก');
}

/// Opens [bill] and checks whether its line of the product shows [mark].
Future<void> _expectBillLine(OrderRobot orders, Bill bill, String mark,
    {required bool shown}) async {
  await orders.openList();
  await orders.openBill(bill);
  expect(orders.lineShows(_product, mark), shown ? findsOneWidget : findsNothing,
      reason: shown ? 'the line should show $mark' : 'nothing is owed now');
  await orders.leaveBill();
}

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

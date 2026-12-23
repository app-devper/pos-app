// A draft Goods Receipt's line is deleted with its bin: the page and the
// server keep the other line. A supplier added from a new receipt's picker
// is offered there and the receipt is made out to them. Run with
// tools/e2e/run.sh <local|hosted> receipt_lines_test.dart.
//
// The line test touches only the run's own product, its draft receipt and
// the kept "E2E supplier", so the hosted target runs it. The supplier test
// is local only: pos-api keeps a deleted supplier, marked INACTIVE. Drafts
// are deleted (pos-api cancels them) at clean-up, before the product and
// the supplier.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'support/api/manage_list_api.dart';
import 'support/api/receive_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/env.dart';
import 'support/fixtures.dart';
import 'support/robots/product_robot.dart';
import 'support/robots/receive_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/run_data.dart';
import 'support/stock_plan.dart';

final _product = RunData.name('receipt line product');
final _reference = '${E2EEnv.runId}-lines';
final _supplier = RunData.name('receipt supplier');
final _supplierReference = '${E2EEnv.runId}-supplier';
final _expiry = expiryOneYearAfter(DateTime.now());

void main() {
  initE2E();

  setUpAll(() => deleteProductAfterFile(_product));

  testWidgets('deleting one line of a draft receipt keeps the other',
      (tester) async {
    // Arrange: a product and a draft receipt of two lines
    final shell = await _signedInShell(tester);
    final products = ProductRobot(shell);
    await products.openList();
    await products.add(NewProduct(
      name: _product,
      barcode: RunData.barcode(14),
      unit: 'ชิ้น',
      price: 25,
      cost: 10,
    ));
    final receives = ReceiveRobot(shell);
    await receives.openList();
    Cleanup.add('draft receive $_reference',
        () => cancelDraftReceivesWithReference(_reference));
    await receives.create(supplierName: keptSupplierName, reference: _reference);
    final first = _line(quantity: 3, cost: 10, lot: 'A');
    final second = _line(quantity: 5, cost: 12, lot: 'B');
    await receives.addItem(first);
    await receives.addItem(second);

    // Act
    await receives.deleteItem(first);

    // Assert: the page and the server keep only the second line
    expect(receives.itemRow(second), findsOneWidget);
    expect(receives.isOnPage(first), isFalse);
    final saved = (await receivesWithReference(_reference)).single;
    expect(saved.items.map((i) => (i.quantity, i.costPrice)), [(5, 12.0)]);
  }, timeout: e2eTestTimeout);

  testWidgets('a supplier added from a new receipt is the one it is for',
      (tester) async {
    // Arrange: clean-up runs last first, so the draft goes before the
    // supplier.
    final receives = ReceiveRobot(await _signedInShell(tester));
    await receives.openList();
    Cleanup.add('supplier "$_supplier"', () => removeSuppliersNamed(_supplier));
    Cleanup.add('draft receive $_supplierReference',
        () => cancelDraftReceivesWithReference(_supplierReference));
    expect(await suppliersNamed(_supplier), isEmpty);

    // Act: the picker lacks the supplier, so create adds it from there
    await receives.create(supplierName: _supplier, reference: _supplierReference);

    // Assert
    final supplier = (await suppliersNamed(_supplier)).single;
    final saved = (await receivesWithReference(_supplierReference)).single;
    expect(saved.supplierId, supplier.id);
  }, skip: E2EEnv.isHosted, timeout: e2eTestTimeout);
}

ReceiptItem _line(
        {required int quantity, required double cost, required String lot}) =>
    ReceiptItem(
      productName: _product,
      quantity: quantity,
      cost: cost,
      lot: '$lot${runLot(E2EEnv.runId)}',
      expiry: _expiry,
    );

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

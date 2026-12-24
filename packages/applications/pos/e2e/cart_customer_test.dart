// A customer added from the cart (ข้อมูลลูกค้า → เพิ่มลูกค้า) is the one the
// sale is for: the cart names them at once, the bill records them, and
// their ประวัติการซื้อ tab under จัดการลูกค้า lists the bill. Run
// with tools/e2e/run.sh local cart_customer_test.dart.
//
// Local target only: pos-api only archives a removed customer, so a
// customer made on the hosted target would stay there for good. The bill is
// cancelled at clean-up, before the product is deleted.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'support/api/customer_api.dart';
import 'support/api/order_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/env.dart';
import 'support/fixtures.dart';
import 'support/robots/cart_robot.dart';
import 'support/robots/customer_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/run_data.dart';

/// Test data only; no real person has this number.
const _phone = '0800000000';

final _customer = RunData.name('cart customer');
final _product = RunData.name('cart customer product');
final _bills = BillLedger(_product);

void main() {
  initE2E();

  testWidgets('a customer added from the cart is the one the bill is for',
      (tester) async {
    // Arrange: clean-up runs last first, so the bill is cancelled before
    // the product and the customer go.
    final shell = await _signedInShell(tester);
    Cleanup.add('customer "$_customer"', () => removeCustomersNamed(_customer));
    deleteProductAfterFile(_product);
    Cleanup.add('bills of "$_product"', _bills.cancelAll);
    final stocked = await stockProduct(shell,
        what: 'cart customer product', barcodeNumber: 13);
    final cart = CartRobot(shell);
    await cart.open();
    await cart.addByBarcode(stocked.barcode);

    // Act
    await cart.addCustomer(_customer, phone: _phone);

    // Assert: saved on the server, and on the cart without picking it
    final customer = (await customersNamed(_customer)).single;
    expect(find.text(customer.code).hitTestable(), findsOneWidget,
        reason: 'the cart names the customer just added');

    // Act
    final before = await _bills.beforeSale();
    await cart.openPayment();
    await cart.submitPayment();

    // Assert
    await cart.expectSold();
    final bill = await _bills.recordNew(before);
    expect(bill.rowTitle, endsWith(' ลูกค้า: $_customer'));

    // Act
    final customers = CustomerRobot(shell);
    await customers.openList();
    await customers.open(_customer, code: customer.code);
    await customers.openPurchaseHistory();

    // Assert
    expect(customers.historyRow(bill.code), findsOneWidget);
  }, skip: E2EEnv.isHosted, timeout: e2eTestTimeout);
}

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

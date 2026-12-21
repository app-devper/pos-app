// A category set to ต้องระบุลูกค้าเมื่อขาย, made through pos-api, is picked
// on a product's edit form; selling that product with no customer is
// refused, naming it, and with a customer it is recorded. Run with
// tools/e2e/run.sh local category_customer_test.dart.
//
// Local target only: it adds a category to the shop. The bill it records is
// cancelled at clean-up, before the product is deleted.

// Package imports:
import 'package:common/injection.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/param.dart';
import 'package:pos/domain/repositories/category_repository.dart';
import 'support/api/manage_list_api.dart';
import 'support/api/order_api.dart';
import 'support/api/product_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/env.dart';
import 'support/fixtures.dart';
import 'support/robots/cart_robot.dart';
import 'support/robots/product_edit_robot.dart';
import 'support/robots/product_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/run_data.dart';
import 'support/sale_customer.dart';

final _category = RunData.name('customer category');
final _product = RunData.name('customer category product');
final _bills = BillLedger(_product);

void main() {
  initE2E();

  testWidgets(
      'a product whose category needs a customer is sold only to a '
      'customer', (tester) async {
    // Arrange: clean-up runs last first, so the bill is cancelled, then the
    // product deleted, then the category.
    final shell = await _signedInShell(tester);
    Cleanup.add(
        'category "$_category"', () => removeCategoriesNamed(_category));
    deleteProductAfterFile(_product);
    Cleanup.add('bills of "$_product"', _bills.cancelAll);
    final category = await _categoryNeedingCustomer();
    final stocked = await stockProduct(shell,
        what: 'customer category product', barcodeNumber: 9);

    // Act: the edit form lists the shop's own category
    final products = ProductRobot(shell);
    await products.open(_product);
    await ProductEditRobot(products).changeCategory(_product, _category);

    // Assert
    expect((await productsNamed(_product)).single.category.toUpperCase(),
        category.value.toUpperCase());

    // Act: no customer
    final cart = CartRobot(shell);
    await cart.open();
    await cart.addByBarcode(stocked.barcode);
    final before = await _bills.beforeSale();
    await cart.openPayment();
    await cart.submitPayment();

    // Assert
    await cart.expectRefused('ข้อผิดพลาด: โปรดเลือกลูกค้าก่อนขาย $_product');
    expect(await billsOfProductSince(_product, before), isEmpty);
    await cart.closePayment();

    // Act: with a customer
    final customer = await saleCustomer();
    await cart.chooseCustomer(customer.name, code: customer.code);
    await cart.openPayment();
    await cart.submitPayment();

    // Assert
    await cart.expectSold();
    final bill = await _bills.recordNew(before);
    expect(bill.rowTitle, endsWith(' ลูกค้า: ${customer.name}'));
  }, skip: E2EEnv.isHosted, timeout: e2eTestTimeout);
}

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

/// The run's category, set to ต้องระบุลูกค้าเมื่อขาย, made through pos-api;
/// the list is read again so the app's forms and checkout know it.
Future<Category> _categoryNeedingCustomer() async {
  final repo = getIt()<CategoryRepository>();
  await repo.createCategory(CategoryParam(
    name: _category,
    value: 'E2EC${E2EEnv.runId}',
    requireCustomerOrder: true,
  ));
  return (await categoriesNamed(_category)).single;
}

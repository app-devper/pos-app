import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/domain/model/customer/param.dart';
import 'package:pos/domain/repositories/customer_repository.dart';
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';
import 'package:pos/presentation/home/main/cart_page.dart';
import 'package:pos/presentation/home/main/customer_search_view_model.dart';
import '../../../support/app_fonts.dart';
import '../../../support/app_languages.dart';
import 'cart_page_sale_test.dart' show registerSellingScreen;

/// A shop with no customers until one is added.
class AddedCustomers implements CustomerRepository {
  final customers = <Customer>[];

  @override
  Future<List<Customer>> getLocalCustomers() async => List.of(customers);

  @override
  Future<Customer> createCustomer(CustomerParam param) async {
    final customer = Customer(
      id: 'c${customers.length + 1}',
      code: 'CU00${customers.length + 1}',
      name: param.name,
      address: param.address,
      phone: param.phone,
      email: param.email,
      status: 'ACTIVE',
      type: customerTypeGeneral,
    );
    customers.add(customer);
    return customer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  testWidgets('a customer added from the cart becomes the cart\'s customer',
      (tester) async {
    // Arrange
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    registerSellingScreen('OD_1');
    final customers = AddedCustomers();
    sl.registerFactory(
        () => CustomerSearchViewModel(customerRepo: customers));
    sl.registerFactory(() => CustomerAddViewModel(customerRepo: customers));
    await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: [thaiLanguages],
        home: Scaffold(body: CartPage())));
    await _settle(tester);

    // Act
    await tester.tap(find.text('ข้อมูลลูกค้า'));
    await _settle(tester);
    await tester.tap(find.text('เพิ่มลูกค้า'));
    await _settle(tester);
    await tester.enterText(_field('ชื่อลูกค้า'), 'สมหญิง');
    await tester.enterText(_field('โทรศัพท์'), '0812345678');
    await tester.tap(find.text('ยืนยัน'));
    await _settle(tester);

    // Assert
    expect(customers.customers.single.name, 'สมหญิง');
    expect(find.text('เลือกลูกค้า'), findsNothing,
        reason: 'the picker has closed');
    expect(find.text('CU001'), findsOneWidget,
        reason: 'the cart names the new customer');
  });
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/number_ext.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/order/order_item.dart';
import 'package:pos/domain/model/product/product.dart';
import '../../../support/form_harness.dart';
import '../../../support/readable_options.dart';
import 'package:pos/presentation/core/order_item_widget.dart';

OrderItem _line() => OrderItem(
      product: ProductUnitItem(
        id: 'p1',
        name: 'เครื่องวัดความดัน',
        category: '',
        status: 'Active',
        createdDate: '',
        unit: ProductUnit(
            id: 'u1',
            productId: 'p1',
            costPrice: 2000,
            unit: 'เครื่อง',
            size: 1,
            barcode: '885',
            volume: 0,
            volumeUnit: ''),
        prices: [
          ProductPrice(
              id: 'pr1',
              productId: 'p1',
              unitId: 'u1',
              customerType: 'General',
              price: 5000),
        ],
        stocks: [],
      ),
      quantity: 1,
      customerType: 'General',
    );

void main() {
  testWidgets('correcting a discount of a thousand baht keeps its thousands',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1000));
    final line = _line()..updateDiscount(1250);
    await tester.pumpWidget(formPageApp(
        Scaffold(body: OrderItemWidget(orderItem: line, onRemove: () {}))));
    final amount = find.byType(TextField).last;
    final shown = tester.widget<TextField>(amount).controller!.text;

    // Act: the cashier deletes the last digit.
    await tester.enterText(amount, shown.substring(0, shown.length - 1));
    await tester.pump();

    // Assert
    expect(line.discount, 1250);
  });

  testWidgets('choosing another price shows the discount as a share of it',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1000));
    final line = _line()..updateDiscount(1000);
    line.product.prices.add(ProductPrice(
        id: 'pr2',
        productId: 'p1',
        unitId: 'u1',
        customerType: 'Wholesaler',
        price: 4000));
    await tester.pumpWidget(formPageApp(
        Scaffold(body: OrderItemWidget(orderItem: line, onRemove: () {}))));
    final percent = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(percent).controller!.text, '20.00');

    // Act
    await tester.tap(find.byType(DropdownButtonFormField<ProductPrice>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('4,000').last);
    await tester.pumpAndSettle();

    // Assert
    expect(line.discount, 1000);
    expect(tester.widget<TextField>(percent).controller!.text, '25.00');
  });

  testWidgets('each price of a line is a readable option on the web',
      (tester) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    useViewport(tester, const Size(800, 1000));
    final line = _line();
    line.product.prices.add(ProductPrice(
        id: 'pr2',
        productId: 'p1',
        unitId: 'u1',
        customerType: 'Wholesaler',
        price: 4000));
    await tester.pumpWidget(formPageApp(
        Scaffold(body: OrderItemWidget(orderItem: line, onRemove: () {}))));

    expect(
        closedDropdownName(
            tester, find.byType(DropdownButtonFormField<ProductPrice>)),
        contains('5,000'));

    // Act
    await tester.tap(find.byType(DropdownButtonFormField<ProductPrice>));
    await tester.pumpAndSettle();

    // Assert
    for (final price in line.product.prices) {
      final name = '฿${formatDouble(price.price)} '
          '${price.getCustomerTypePrice()}';
      expect(hasReadableOption(tester, name), isTrue,
          reason: 'no node reads "$name" alone');
    }
    semantics.dispose();
  });
}

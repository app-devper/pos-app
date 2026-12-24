// A product's detail says how much was sold with no stock to cover it (its
// Sold first). pos-api counts a sale with no stock down (`soldFirst: -2`
// after 2 such units) and a cancel back up; the detail shows the units
// sold, 2, and offers to clear them.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/presentation/product/main/product_detail_widget.dart';
import 'package:pos/presentation/product/stock/stock_adjustment_history_view_model.dart';
import '../../../support/app_languages.dart';
import '../../inventory_history_view_models_test.dart' as history_tabs;
import '../product_navigation_test.dart' as products;

const _soldFirstLabel = 'ขายก่อน (Sold First)';
const _clear = 'ล้างค่าขายก่อน';

Product _paracetamol({required int soldFirst}) {
  final product = products.paracetamol();
  return Product(
    id: product.id,
    name: product.name,
    status: product.status,
    category: product.category,
    createdDate: product.createdDate,
    soldFirst: soldFirst,
    units: product.units,
    prices: product.prices,
    stocks: product.stocks,
  );
}

Future<void> _showDetail(WidgetTester tester, Product product,
    {void Function(String productId)? onClear}) async {
  sl.registerFactory(() => StockAdjustmentHistoryViewModel(
      stockAdjustmentRepo: history_tabs.FakeStockAdjustmentRepository()));
  addTearDown(() => sl.unregister<StockAdjustmentHistoryViewModel>());
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: const [thaiLanguages],
    home: Scaffold(
      body: ProductDetailWidget(
        product: product,
        onBack: () {},
        onEdit: () {},
        onClickEdit: () {},
        onClearSoldFirst: onClear,
      ),
    ),
  ));
  await tester.pump();
}

/// The text on the same row as the Sold first label.
Finder _soldFirstValue(String value) => find.descendant(
    of: find.ancestor(
        of: find.text(_soldFirstLabel), matching: find.byType(ListTile)),
    matching: find.text(value));

void main() {
  testWidgets('2 units sold with no stock show as 2 sold first, clearable',
      (tester) async {
    // Arrange
    final cleared = <String>[];

    // Act
    await _showDetail(tester, _paracetamol(soldFirst: -2),
        onClear: cleared.add);

    // Assert
    expect(find.text(_soldFirstLabel), findsOneWidget);
    expect(_soldFirstValue('2'), findsOneWidget);

    // Act
    await tester.tap(find.text(_clear));

    // Assert
    expect(cleared, ['p-1']);
  });

  testWidgets('nothing sold first shows no sold first row', (tester) async {
    // Act
    await _showDetail(tester, _paracetamol(soldFirst: 0), onClear: (_) {});

    // Assert
    expect(find.text(_soldFirstLabel), findsNothing);
    expect(find.text(_clear), findsNothing);
  });
}

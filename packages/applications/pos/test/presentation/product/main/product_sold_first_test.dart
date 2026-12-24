// A product's detail says how much was sold with no stock to cover it (its
// Sold first). pos-api counts a sale with no stock down (`soldFirst: -2`
// after 2 such units) and a cancel back up; the detail shows the units
// sold, 2, and offers to clear them once the user confirms. A count above 0
// (a bill cancelled after its sold first was cleared) is not shown.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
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
const _question = 'ยืนยันการล้างค่าขายก่อน 2 ของ Paracetamol';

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
    localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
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
  testWidgets('2 units sold with no stock show as 2 sold first', (tester) async {
    // Act
    await _showDetail(tester, _paracetamol(soldFirst: -2), onClear: (_) {});

    // Assert
    expect(find.text(_soldFirstLabel), findsOneWidget);
    expect(_soldFirstValue('2'), findsOneWidget);
    expect(find.text(_clear), findsOneWidget);
  });

  testWidgets('clearing sold first asks first, and clears only when confirmed',
      (tester) async {
    // Arrange
    final cleared = <String>[];
    await _showDetail(tester, _paracetamol(soldFirst: -2),
        onClear: cleared.add);

    // Act
    await tester.tap(find.text(_clear));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(_question), findsOneWidget);
    expect(cleared, isEmpty, reason: 'nothing is cleared before the answer');

    // Act
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Assert
    expect(cleared, isEmpty, reason: 'cancelled: nothing cleared');

    // Act
    await tester.tap(find.text(_clear));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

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

  testWidgets('a count above 0 shows no sold first row', (tester) async {
    // Act
    await _showDetail(tester, _paracetamol(soldFirst: 2), onClear: (_) {});

    // Assert
    expect(find.text(_soldFirstLabel), findsNothing);
    expect(find.text(_clear), findsNothing);
  });
}

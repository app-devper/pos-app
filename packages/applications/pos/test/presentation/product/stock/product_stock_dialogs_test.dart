// The stock tab's ปรับจำนวนคงเหลือ and จัดเรียงสต็อก dialogs, found while
// e2e/stock_lots_test.dart drove them for the first time.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/stock/product_stock_quantity_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_sequence_widget.dart';

/// Records what the dialogs send.
class _Stocks implements ProductRepository {
  final quantities = <int>[];

  @override
  Future<ProductStock> updateProductStockQuantityById(
      String id, UpdateProductStockQuantityParam param) async {
    quantities.add(param.quantity);
    return _lot('s1', sequence: 1, quantity: param.quantity);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProductStock _lot(String id,
        {required int sequence,
        String lot = '',
        int quantity = 10,
        double price = 0,
        double cost = 0}) =>
    ProductStock(
      id: id,
      unitId: 'u1',
      productId: 'p1',
      receiveCode: '',
      sequence: sequence,
      lotNumber: lot,
      costPrice: cost,
      price: price,
      import: quantity,
      quantity: quantity,
      expireDate: '2030-01-31T00:00:00Z',
      importDate: '2026-12-23T00:00:00Z',
    );

Future<void> _pump(WidgetTester tester, Widget dialog) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: [CommonLocalizationsDelegate()],
    home: Scaffold(body: SizedBox(width: 400, height: 600, child: dialog)),
  ));
  await tester.pump();
}

Future<void> _key(WidgetTester tester, String digits) async {
  for (final c in digits.split('')) {
    await tester.tap(find.byKey(Key('btn_$c')));
    await tester.pump();
  }
}

void main() {
  late _Stocks stocks;

  setUp(() {
    stocks = _Stocks();
    sl.registerSingleton<ProductRepository>(stocks);
  });

  tearDown(() async => sl.reset());

  group('ปรับจำนวนคงเหลือ', () {
    // It used to send 0: one stray tap emptied the lot.
    testWidgets('confirming with nothing typed changes nothing',
        (tester) async {
      await _pump(
          tester,
          ProductStockQuantityWidget(
              stock: _lot('s1', sequence: 1), onComplete: (_) {}));

      await tester.tap(find.text('ยืนยัน'));
      await tester.pump();

      expect(stocks.quantities, isEmpty);
    });

    // A lot is received up to 9999 (the lot form's limit).
    testWidgets('takes as many digits as a lot can be received with',
        (tester) async {
      await _pump(
          tester,
          ProductStockQuantityWidget(
              stock: _lot('s1', sequence: 1), onComplete: (_) {}));

      await _key(tester, '1200');
      await tester.tap(find.text('ยืนยัน'));
      await tester.pump();

      expect(stocks.quantities, [1200]);
    });
  });

  group('จัดเรียงสต็อก', () {
    // Two lots received the same day differed only in what they held.
    testWidgets('names each lot, and its cost and price in Thai',
        (tester) async {
      await _pump(
          tester,
          ProductStockSequenceWidget(
              unit: 'ชิ้น',
              stocks: [
                _lot('s1', sequence: 1, lot: 'A1', cost: 10, price: 30),
                _lot('s2', sequence: 2, lot: 'B2', quantity: 3),
              ],
              onComplete: (_) {}));

      expect(find.textContaining('ล็อต A1'), findsOneWidget);
      expect(find.textContaining('ล็อต B2'), findsOneWidget);
      expect(find.text('ต้นทุน ฿10.00 · ราคาขาย ฿30.00'), findsOneWidget);
      expect(find.textContaining('Cost'), findsNothing);
      expect(find.textContaining('Price'), findsNothing);
    });

    testWidgets('leaves the stock tab\'s own list as it was', (tester) async {
      final shown = [
        _lot('s2', sequence: 2, lot: 'B2'),
        _lot('s1', sequence: 1, lot: 'A1'),
      ];

      await _pump(
          tester,
          ProductStockSequenceWidget(
              unit: 'ชิ้น', stocks: shown, onComplete: (_) {}));

      expect([for (final s in shown) s.id], ['s2', 's1']);
      expect(tester.getTopLeft(find.textContaining('ล็อต A1')).dy,
          lessThan(tester.getTopLeft(find.textContaining('ล็อต B2')).dy),
          reason: 'the dialog lists them by their order');
    });
  });
}

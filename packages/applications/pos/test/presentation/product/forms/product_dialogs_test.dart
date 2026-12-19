// The lot, stock adjustment, price and unit dialogs: they refuse bad input at
// the field, scroll over the keyboard, and stay open when the barrier is
// tapped.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/stock_adjustment/param.dart';
import 'package:pos/domain/model/stock_adjustment/stock_adjustment.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/domain/repositories/stock_adjustment_repository.dart';
import 'package:pos/presentation/product/price/product_price_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_widget.dart';
import 'package:pos/presentation/product/stock/stock_adjustment_widget.dart';
import 'package:pos/presentation/product/unit/product_unit_widget.dart';
import '../../../support/app_languages.dart';

class RecordingProducts implements ProductRepository {
  final addedStocks = <ProductStockParam>[];
  final updatedStocks = <ProductStockParam>[];
  final addedPrices = <ProductPriceParam>[];
  final updatedUnits = <ProductUnitParam>[];

  @override
  Future<ProductStock> addProductStock(ProductStockParam param) async {
    addedStocks.add(param);
    return _lot();
  }

  @override
  Future<ProductStock> updateProductStockById(
      String id, ProductStockParam param) async {
    updatedStocks.add(param);
    return _lot();
  }

  @override
  Future<ProductPrice> addProductPrice(ProductPriceParam param) async {
    addedPrices.add(param);
    return _price();
  }

  @override
  Future<ProductUnit> updateProductUnitById(
      String id, ProductUnitParam param) async {
    updatedUnits.add(param);
    return _unit();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class RecordingAdjustments implements StockAdjustmentRepository {
  final created = <CreateStockAdjustmentParam>[];

  @override
  Future<StockAdjustment> createStockAdjustment(
      CreateStockAdjustmentParam param) async {
    created.add(param);
    return StockAdjustment(
      id: 'a1',
      code: 'A1',
      productId: param.productId,
      stockId: param.stockId,
      reason: param.reason,
      note: param.note,
      delta: param.delta,
      before: 10,
      after: 10 + param.delta,
      createdDate: '2026-11-30T00:00:00Z',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProductUnit _unit({int size = 12}) => ProductUnit(
      id: 'u1',
      productId: 'p-1',
      costPrice: 5,
      unit: 'กล่อง',
      size: size,
      barcode: '8851234',
      volume: 0,
      volumeUnit: '',
    );

ProductPrice _price({String customerType = 'Regular'}) => ProductPrice(
      id: 'pr1',
      unitId: 'u1',
      productId: 'p-1',
      price: 10,
      customerType: customerType,
    );

ProductStock _lot({double price = 10, double costPrice = 4}) => ProductStock(
      id: 's1',
      unitId: 'u1',
      productId: 'p-1',
      receiveCode: '',
      sequence: 1,
      lotNumber: 'L1',
      costPrice: costPrice,
      price: price,
      import: 10,
      quantity: 10,
      expireDate: '2030-01-31T00:00:00Z',
      importDate: '2026-11-26T00:00:00Z',
    );

const _phone = Size(360, 640);
const _keyboard = 300.0;
const _largeText = 1.3;

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5));

Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

Future<void> enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pump();
  await tester.enterText(field(label), text);
  await tester.pump();
}

Future<void> tapAction(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'ยืนยัน'));
  await settle(tester);
}

/// A page with one button that opens the dialog [open] builds.
Future<void> pumpOpener(
  WidgetTester tester,
  void Function(BuildContext) open, {
  Size size = const Size(800, 1200),
  double keyboard = 0,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => open(context),
          child: const Text('เปิด'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('เปิด'));
  await settle(tester);
}

void main() {
  late RecordingProducts products;
  late RecordingAdjustments adjustments;

  setUp(() {
    products = RecordingProducts();
    adjustments = RecordingAdjustments();
    sl.registerFactory<ProductRepository>(() => products);
    sl.registerFactory<StockAdjustmentRepository>(() => adjustments);
  });

  tearDown(() async {
    await sl.reset();
  });

  void openLot(BuildContext context, {ProductStock? stock}) =>
      ProductStockWidget.show(
        context,
        unit: _unit(),
        price: _price(customerType: 'General'),
        stock: stock,
        onComplete: (_) {},
      );

  void openAdjust(BuildContext context) => StockAdjustmentWidget.show(
        context,
        stock: _lot(),
        onComplete: () {},
      );

  void openPrice(BuildContext context) => ProductPriceWidget.show(
        context,
        unit: _unit(),
        prices: [_price()],
        price: _price(),
        onComplete: (_) {},
      );

  void openUnit(BuildContext context) => ProductUnitWidget.show(
        context,
        productId: 'p-1',
        unit: _unit(),
        onComplete: (_) {},
      );

  group('the lot form', () {
    Future<void> fillLot(WidgetTester tester,
        {String? price, String? cost}) async {
      await enter(tester, 'จำนวนที่นำเข้า', '5');
      if (price != null) await enter(tester, 'ราคาขายต่อหน่วย', price);
      if (cost != null) await enter(tester, 'ราคาทุนต่อหน่วย', cost);
      await enter(tester, 'วันหมดอายุ', '31/01/2030');
    }

    // A blank or 0 price or cost means "follow the unit's".
    for (final blank in ['', '0']) {
      testWidgets('a sale price and cost of "$blank" follow the unit, sent as 0',
          (tester) async {
        await pumpOpener(tester, openLot);
        await fillLot(tester, price: blank, cost: blank);

        await tapAction(tester);

        expect(find.textContaining('กรุณากรอกราคา'), findsNothing);
        expect(find.textContaining('ต้องมากกว่า 0'), findsNothing);
        expect(products.addedStocks.single.price, 0);
        expect(products.addedStocks.single.costPrice, 0);
      });
    }

    testWidgets('a lot that follows the unit is saved with a new expiry',
        (tester) async {
      final following = _lot(price: 0, costPrice: 0);
      await pumpOpener(tester, (c) => openLot(c, stock: following));
      expect(
          tester.widget<TextField>(field('ราคาขายต่อหน่วย')).controller!.text,
          isEmpty);

      await enter(tester, 'วันหมดอายุ', '28/02/2031');
      await tapAction(tester);

      expect(find.textContaining('กรุณากรอกราคา'), findsNothing);
      expect(products.updatedStocks.single.price, 0);
      expect(products.updatedStocks.single.costPrice, 0);
    });

    for (final (text, why) in [
      ('31/02/2030', 'รูปแบบวันที่ไม่ถูกต้อง'),
      ('31/01/2573', 'โปรดระบุปีเป็น ค.ศ.'),
    ]) {
      testWidgets('an expiry of $text is refused at the field', (tester) async {
        await pumpOpener(tester, openLot);
        await fillLot(tester);
        await enter(tester, 'วันหมดอายุ', text);

        await tapAction(tester);

        expect(find.text(why), findsOneWidget);
        expect(products.addedStocks, isEmpty);
      });
    }

    testWidgets('the calendar opens on a date it cannot show', (tester) async {
      await pumpOpener(tester, openLot);
      await enter(tester, 'วันหมดอายุ', '31/01/2573');

      await tester.tap(find.descendant(
          of: field('วันหมดอายุ'), matching: find.byIcon(Icons.calendar_today)));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    testWidgets('a negative price is refused at the field', (tester) async {
      await pumpOpener(tester, openLot);
      await fillLot(tester);
      // Past the input formatter, as a paste would arrive.
      tester.widget<TextField>(field('ราคาขายต่อหน่วย')).controller!.text =
          '-1';

      await tapAction(tester);

      expect(find.text('ราคาขายต่อหน่วยต้องไม่ติดลบ'), findsOneWidget);
      expect(products.addedStocks, isEmpty);
    });

    testWidgets('sends the lot once price and cost are given', (tester) async {
      await pumpOpener(tester, openLot);
      await fillLot(tester, price: '12.5', cost: '8');

      await tapAction(tester);

      expect(products.addedStocks.single.price, 12.5);
      expect(products.addedStocks.single.costPrice, 8);
    });
  });

  group('the stock adjustment', () {
    Future<void> chooseReason(WidgetTester tester) async {
      await tester.tap(find.text('เหตุผลการปรับสต็อก'));
      await settle(tester);
      await tester.tap(find.text('อื่นๆ').last);
      await settle(tester);
    }

    testWidgets('refuses a decrease of more than the lot holds',
        (tester) async {
      await pumpOpener(tester, openAdjust);
      await chooseReason(tester);
      await tester.tap(find.text('ลดสต็อก'));
      await tester.pump();
      await enter(tester, 'จำนวน', '50');

      await tapAction(tester);

      expect(find.text('ลดได้ไม่เกิน 10'), findsOneWidget);
      expect(adjustments.created, isEmpty);
    });

    testWidgets('allows a decrease of the whole lot', (tester) async {
      await pumpOpener(tester, openAdjust);
      await chooseReason(tester);
      await tester.tap(find.text('ลดสต็อก'));
      await tester.pump();
      await enter(tester, 'จำนวน', '10');

      await tapAction(tester);

      expect(adjustments.created.single.delta, -10);
    });

    testWidgets('allows an increase beyond the lot', (tester) async {
      await pumpOpener(tester, openAdjust);
      await chooseReason(tester);
      await enter(tester, 'จำนวน', '50');

      await tapAction(tester);

      expect(adjustments.created.single.delta, 50);
    });

    testWidgets('a missing reason is an error at the dropdown, not an alert',
        (tester) async {
      await pumpOpener(tester, openAdjust);
      await enter(tester, 'จำนวน', '2');

      await tapAction(tester);

      expect(find.text('โปรดระบุเหตุผลการปรับสต็อก'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
          find.descendant(
              of: find.byType(DropdownButtonFormField<String>),
              matching: find.text('โปรดระบุเหตุผลการปรับสต็อก')),
          findsOneWidget);
      expect(adjustments.created, isEmpty);
    });
  });

  group('over the keyboard on a phone at large text', () {
    final dialogs =
        <String, ({void Function(BuildContext) open, String? delete})>{
      'the lot form': (
        open: (c) => openLot(c, stock: _lot()),
        delete: 'ลบสต็อกสินค้า',
      ),
      'the stock adjustment': (open: openAdjust, delete: null),
      'the price form': (open: openPrice, delete: 'ลบราคาขาย'),
      'the unit form': (open: openUnit, delete: 'ลบหน่วยนับ กล่อง'),
    };

    dialogs.forEach((name, dialog) {
      testWidgets('$name does not overflow and reaches its delete',
          (tester) async {
        await pumpOpener(tester, dialog.open,
            size: _phone, keyboard: _keyboard, textScale: _largeText);

        expect(tester.takeException(), isNull);
        final delete = dialog.delete;
        if (delete == null) return;
        await tester.ensureVisible(find.text(delete));
        await tester.pump();
        await tester.tap(find.text(delete));
        await settle(tester);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('a tap on the barrier', () {
    final dialogs = <String, void Function(BuildContext)>{
      'the lot form': openLot,
      'the stock adjustment': openAdjust,
      'the price form': openPrice,
      'the unit form': openUnit,
    };

    dialogs.forEach((name, open) {
      testWidgets('does not close $name', (tester) async {
        await pumpOpener(tester, open);

        await tester.tapAt(const Offset(10, 10));
        await settle(tester);

        expect(find.widgetWithText(TextButton, 'ยืนยัน'), findsOneWidget);
      });
    });
  });
}

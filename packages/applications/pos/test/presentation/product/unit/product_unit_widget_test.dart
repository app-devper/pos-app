// The unit form: adding a unit (it had no way in, and pos-api refused the
// form's request: it sent no selling price), and what pos-api keeps fixed on
// a unit.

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
import 'package:pos/presentation/product/unit/product_unit_widget.dart';

/// Records the units and prices added.
class _Catalogue implements ProductRepository {
  final units = <ProductUnitParam>[];
  final prices = <ProductPriceParam>[];

  @override
  Future<ProductUnit> addProductUnit(ProductUnitParam param) async {
    units.add(param);
    return _unit('u-new', unit: param.unit, size: param.size);
  }

  @override
  Future<ProductPrice> addProductPrice(ProductPriceParam param) async {
    prices.add(param);
    return ProductPrice(
        id: 'pr-new',
        productId: param.productId,
        unitId: param.unitId,
        customerType: param.customerType,
        price: param.price);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProductUnit _unit(String id, {String unit = 'ชิ้น', int size = 1}) =>
    ProductUnit(
        id: id,
        productId: 'p1',
        costPrice: 9,
        unit: unit,
        size: size,
        barcode: '885000',
        volume: 0,
        volumeUnit: '');

Future<void> _pump(WidgetTester tester, Widget form) async {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: [CommonLocalizationsDelegate()],
    home: Scaffold(body: form),
  ));
  await tester.pump();
}

Finder _field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

bool _readOnly(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).readOnly;

Future<void> _fillNewUnit(WidgetTester tester) async {
  await tester.enterText(_field('ชื่อหน่วยนับ'), 'กล่อง');
  await tester.enterText(_field('ขนาดบรรจุ'), '10');
  await tester.enterText(_field('ราคาทุนต่อหน่วย'), '90');
  await tester.enterText(_field('ราคาขายต่อหน่วย'), '240');
  await tester.enterText(_field('บาร์โค้ด'), '885001');
  await tester.pump();
}

void main() {
  late _Catalogue catalogue;

  setUp(() {
    catalogue = _Catalogue();
    sl.registerSingleton<ProductRepository>(catalogue);
  });

  tearDown(() async => sl.reset());

  testWidgets('a new unit is saved with its selling price', (tester) async {
    await _pump(tester,
        ProductUnitWidget(productId: 'p1', onComplete: (_) {}));
    await _fillNewUnit(tester);

    await tester.tap(find.text('ยืนยัน'));
    await tester.pump();

    // pos-api creates the General price with the unit, in one transaction;
    // the form sent 0, which it refuses as missing.
    expect([for (final u in catalogue.units) '${u.unit} ${u.size} ${u.price}'],
        ['กล่อง 10 240.0']);
    expect(catalogue.prices, isEmpty, reason: 'no second request');
  });

  testWidgets('the main unit keeps its name and size', (tester) async {
    await _pump(
        tester,
        ProductUnitWidget(
            productId: 'p1',
            unit: _unit('u1'),
            isMain: true,
            onComplete: (_) {}));

    expect(_readOnly(tester, 'ชื่อหน่วยนับ'), isTrue);
    expect(_readOnly(tester, 'ขนาดบรรจุ'), isTrue);
    expect(_field('ราคาขายต่อหน่วย'), findsNothing,
        reason: 'an existing unit is priced on the ราคา tab');
  });

  testWidgets('a unit that holds stock keeps its size, not its name',
      (tester) async {
    await _pump(
        tester,
        ProductUnitWidget(
            productId: 'p1',
            unit: _unit('u2', unit: 'กล่อง', size: 10),
            sizeFixed: true,
            onComplete: (_) {}));

    expect(_readOnly(tester, 'ชื่อหน่วยนับ'), isFalse);
    expect(_readOnly(tester, 'ขนาดบรรจุ'), isTrue);
  });
}

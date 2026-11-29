// The สินค้า list's stock pills: ทั้งหมด, ใกล้หมด and หมด, each with how
// many products it holds, narrowing the list together with the search.

import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/main/product_list_row.dart';
import 'package:pos/presentation/product/main/products_state.dart';
import 'package:pos/presentation/product/main/products_view_model.dart';
import 'package:pos/presentation/product/main/products_widget.dart';

import '../../../support/app_fonts.dart';
import '../../../support/app_languages.dart';
import '../../../support/selling_products.dart';

class _Catalogue implements ProductRepository {
  final List<Product> products;
  _Catalogue(this.products);

  @override
  Stream<void> get catalogueChanges => const Stream.empty();

  @override
  Future<List<Product>> getLocalProducts() async => products;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _catalogue = [
  sellingProduct('a', name: 'Paracetamol', quantity: 48, minStock: 5),
  sellingProduct('b', name: 'Paraffin', quantity: 3, minStock: 5),
  sellingProduct('c', name: 'Amoxicillin', quantity: 0, minStock: 5),
  sellingProduct('d', name: 'Plaster', quantity: 2, minStock: 10),
];

List<String> _names(ProductsState state) => [for (final p in state.items) p.name];

void main() {
  group('ProductsViewModel', () {
    test('counts each stock level over what the search finds', () async {
      final vm = ProductsViewModel(productRepo: _Catalogue(_catalogue));

      await vm.searchProduct('', false);
      expect(vm.state.value.counts, (all: 4, low: 2, out: 1));

      await vm.searchProduct('para', false);
      expect(vm.state.value.counts, (all: 2, low: 1, out: 0));
    });

    test('a stock filter narrows the list, together with the search',
        () async {
      final vm = ProductsViewModel(productRepo: _Catalogue(_catalogue));
      await vm.searchProduct('', false);

      vm.selectStockFilter(ProductStockFilter.low);
      expect(_names(vm.state.value), ['Paraffin', 'Plaster']);
      expect(vm.state.value.stockFilter, ProductStockFilter.low);

      await vm.searchProduct('para', false);
      expect(_names(vm.state.value), ['Paraffin']);
      expect(vm.state.value.counts.all, 2, reason: 'counts ignore the pill');

      vm.selectStockFilter(ProductStockFilter.out);
      await vm.searchProduct('', false);
      expect(_names(vm.state.value), ['Amoxicillin']);

      vm.selectStockFilter(ProductStockFilter.all);
      expect(_names(vm.state.value), hasLength(4));
    });
  });

  group('ProductsWidget', () {
    setUpAll(loadAppFonts);
    tearDown(() async => sl.reset());

    /// The list [width] wide; in a [screen] that wide (the window), by
    /// default a phone's own width.
    Future<void> pump(WidgetTester tester,
        {double width = 400, double textScale = 1, double? screen}) async {
      final window = screen ?? width;
      tester.view.physicalSize = Size(window, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      sl.registerFactory(
          () => ProductsViewModel(productRepo: _Catalogue(_catalogue)));
      await tester.pumpWidget(MaterialApp(
        theme: CustomTheme.mainTheme,
        localizationsDelegates: const [thaiLanguages],
        home: MediaQuery(
          data: MediaQueryData(
              size: Size(window, 800),
              textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: ProductsWidget(
                    onSelected: (_) {}, onMenu: () {}, onAdd: () {}),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('a 250 px pane at a large text size shows every pill whole',
        (tester) async {
      await pump(tester, width: 250, textScale: 1.3);

      expect(tester.takeException(), isNull);
      final pane = tester.getRect(find.byType(ProductsWidget));
      for (final pill in ['ทั้งหมด 4', 'ใกล้หมด 2', 'หมด 1']) {
        final rect = tester.getRect(find.text(pill));
        expect(rect.right, lessThanOrEqualTo(pane.right), reason: pill);
      }
    });

    // The desktop's 320 px pane and a tablet's 250 px one, in a wide
    // window; a 320 px phone, whose row also holds the ⋮ menu.
    for (final (width, screen, least) in [
      (320.0, 1400.0, 150.0),
      (250.0, 1024.0, 90.0),
      (320.0, 320.0, 80.0),
    ]) {
      testWidgets(
          'the search keeps a usable text area: $width px in $screen px',
          (tester) async {
        await pump(tester, width: width, screen: screen);

        final text = tester.getRect(find.byType(EditableText));
        expect(text.width, greaterThanOrEqualTo(least));
      });
    }

    testWidgets('the sort button names the order it shows, and a tap swaps it',
        (tester) async {
      await pump(tester);

      expect(find.text('ชื่อ'), findsOneWidget);
      expect(find.byTooltip('เรียงตามคงเหลือ'), findsOneWidget);

      await tester.tap(find.text('ชื่อ'));
      await tester.pump();

      expect(find.text('คงเหลือ'), findsOneWidget);
      expect(find.byTooltip('เรียงตามชื่อ'), findsOneWidget);
    });

    testWidgets('the search field looks like the selling screen\'s',
        (tester) async {
      await pump(tester);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.fillColor, AppColors.light.surfaceSunken);
      expect((field.decoration?.enabledBorder as OutlineInputBorder?)
          ?.borderRadius, BorderRadius.circular(AppRadius.search));
      expect(find.byTooltip('ล้างคำค้น'), findsNothing,
          reason: 'an empty search has nothing to clear');

      await tester.enterText(find.byType(TextField), 'para');
      await tester.pump();
      await tester.tap(find.byTooltip('ล้างคำค้น'));
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty);
    });

    testWidgets('the pills say how many each holds; ใกล้หมด is in the '
        'warning tone', (tester) async {
      await pump(tester);

      final pills = tester.widget<FilterPills<ProductStockFilter>>(
          find.byType(FilterPills<ProductStockFilter>));
      expect([for (final p in pills.items) p.text],
          ['ทั้งหมด 4', 'ใกล้หมด 2', 'หมด 1']);
      expect(pills.items[1].tone, AppTagTone.warning);
      expect(pills.selected, ProductStockFilter.all);
    });

    testWidgets('a pill narrows the rows', (tester) async {
      await pump(tester);

      await tester.tap(find.text('หมด 1'));
      await tester.pump();

      expect(find.byType(ProductListRow), findsOneWidget);
      expect(find.text('Amoxicillin'), findsOneWidget);
    });

    testWidgets('a row names its category with a tag', (tester) async {
      await pump(tester);

      final row = find.ancestor(
          of: find.text('Paracetamol'), matching: find.byType(ProductListRow));
      final tag = tester.widget<AppTag>(
          find.descendant(of: row, matching: find.byType(AppTag)));
      expect(tag.label, 'สินค้าอื่นๆ');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pill that matches nothing says so, not that the shop has '
        'no products', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      sl.registerFactory(() => ProductsViewModel(
          productRepo:
              _Catalogue([sellingProduct('a', name: 'Paracetamol')])));
      await tester.pumpWidget(MaterialApp(
        theme: CustomTheme.mainTheme,
        localizationsDelegates: const [thaiLanguages],
        home: Scaffold(
          body: ProductsWidget(
              onSelected: (_) {}, onMenu: () {}, onAdd: () {}),
        ),
      ));
      await tester.pump();

      await tester.tap(find.text('หมด 0'));
      await tester.pump();

      expect(find.text('ยังไม่มีสินค้า'), findsNothing);
      expect(find.text('เพิ่มสินค้ารายการแรก'), findsNothing);
    });

    // The 320 px list beside a product's detail, at a large text size: a
    // long name keeps room of its own, the longest category shortens.
    testWidgets('a long name and the longest category share a 320 px row '
        'at a large text size', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name =
          'ยาแก้ปวดลดไข้ชนิดเม็ดเคลือบฟิล์มสำหรับผู้ใหญ่และเด็กอายุมากกว่าสิบสองปี';
      sl.registerFactory(() => ProductsViewModel(
          productRepo: _Catalogue([
            sellingProduct('a', name: name, category: 'BeautyProducts'),
          ])));
      await tester.pumpWidget(MaterialApp(
        theme: CustomTheme.mainTheme,
        localizationsDelegates: const [thaiLanguages],
        home: Scaffold(
          body: ProductsWidget(
              onSelected: (_) {}, onMenu: () {}, onAdd: () {}),
        ),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      final nameBox = tester.getSize(find.text(name));
      expect(nameBox.width, greaterThan(140),
          reason: 'the name keeps at least half the row');
      final tag = tester.getSize(find.byType(AppTag));
      expect(tag.width, lessThanOrEqualTo(96));
    });

    testWidgets('an uncategorised product carries no tag', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      sl.registerFactory(() => ProductsViewModel(
          productRepo: _Catalogue(
              [sellingProduct('a', name: 'Paracetamol', category: 'None')])));
      await tester.pumpWidget(MaterialApp(
        theme: CustomTheme.mainTheme,
        localizationsDelegates: const [thaiLanguages],
        home: Scaffold(
          body: ProductsWidget(
              onSelected: (_) {}, onMenu: () {}, onAdd: () {}),
        ),
      ));
      await tester.pump();

      expect(find.byType(AppTag), findsNothing);
    });

    // Adding a product is the list's main action: a visible button on every
    // screen size, not a row of a menu.
    for (final width in [390.0, 320.0]) {
      testWidgets('a filled add button sits beside the search at $width px',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var added = 0;
        sl.registerFactory(
            () => ProductsViewModel(productRepo: _Catalogue(_catalogue)));
        await tester.pumpWidget(MaterialApp(
          theme: CustomTheme.mainTheme,
          localizationsDelegates: const [thaiLanguages],
          home: Scaffold(
            body: ProductsWidget(
                onSelected: (_) {}, onMenu: () {}, onAdd: () => added++),
          ),
        ));
        await tester.pump();

        final button = find.byTooltip('เพิ่มสินค้า');
        expect(button, findsOneWidget);
        expect(
            find.ancestor(of: button, matching: find.byType(IconButton)),
            findsOneWidget);
        final style = tester
            .widget<IconButton>(find.ancestor(
                of: button, matching: find.byType(IconButton)))
            .style;
        expect(style?.backgroundColor?.resolve({}), AppColors.light.primaryFill);
        final search = tester.getRect(find.byType(TextField));
        expect((tester.getCenter(button).dy - search.center.dy).abs(),
            lessThan(8));

        await tester.tap(button);
        expect(added, 1);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

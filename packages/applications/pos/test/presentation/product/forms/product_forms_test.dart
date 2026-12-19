import 'dart:async';

import 'package:pos/domain/model/product/request_drug_info.dart';
import 'package:common/localizations/localizations_delegate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/category_repository.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/add/product_add_page.dart';
import 'package:pos/presentation/product/add/product_add_view_model.dart';
import 'package:pos/presentation/product/edit/product_edit_page.dart';
import 'package:pos/presentation/product/edit/product_edit_view_model.dart';

import '../../../support/app_languages.dart';
import '../product_navigation_test.dart' as nav;

/// A catalogue that remembers what the forms sent it.
class RecordingProducts implements ProductRepository {
  final Product? product;
  final created = <CreateProductParam>[];
  final updated = <ProductParam>[];

  /// When set, the load waits for it: the refetch arrives late.
  Completer<void>? gate;

  RecordingProducts({this.product});

  @override
  Future<Product> addProduct(CreateProductParam param) async {
    created.add(param);
    return nav.paracetamol();
  }

  @override
  Future<Product> updateProductById(
      String productId, ProductParam param) async {
    updated.add(param);
    return nav.paracetamol();
  }

  @override
  Future<Product?> getLocalProductById(String id) async {
    await gate?.future;
    return product;
  }

  @override
  Future<String> generateSerialNumber() async => 'SN-777';

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class NoCategories implements CategoryRepository {
  @override
  Future<List<Category>> getLocalCategories() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5));

Widget app(Widget page, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(body: page),
    );

Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

String textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

/// Sets the text without the field's input formatters, as a paste or a
/// value from elsewhere would.
void setRaw(WidgetTester tester, String label, String text) {
  tester.widget<TextField>(field(label)).controller!.text = text;
}

Future<void> enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pump();
  await tester.enterText(field(label), text);
  await tester.pump();
}

Future<void> tapAction(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(TextButton, label));
  await settle(tester);
}

void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  late RecordingProducts products;

  setUp(() {
    products = RecordingProducts(product: nav.paracetamol());
    sl.registerFactory(() => ProductEditViewModel(productRepo: products));
    sl.registerFactory(() => ProductAddViewModel(
        productRepo: products, categoryRepo: NoCategories()));
  });

  tearDown(() async {
    await sl.reset();
  });

  group('ProductEditPage', () {
    Future<void> pumpEdit(WidgetTester tester, {double textScale = 1}) async {
      useSize(tester, const Size(800, 1200));
      await tester.pumpWidget(app(
        ProductEditPage(
          product: nav.paracetamol(),
          onBack: () {},
          onEdit: () {},
          onRemove: () {},
        ),
        textScale: textScale,
      ));
      await settle(tester);
    }

    testWidgets('a cleared name is refused at the field and not saved',
        (tester) async {
      await pumpEdit(tester);

      await enter(tester, 'ชื่อสินค้า', '   ');
      await tapAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อสินค้า'), findsOneWidget);
      expect(products.updated, isEmpty);
    });

    testWidgets('saving keeps what the form does not show', (tester) async {
      // Arrange: pos-api overwrites the English name and the drug info whole.
      final held = nav.paracetamol()
        ..nameEn = 'Paracetamol 500'
        ..drugInfo = RequestDrugInfo(drugInteractions: ['warfarin']);
      products = RecordingProducts(product: held);
      await pumpEdit(tester);

      // Act
      await enter(tester, 'ชื่อสินค้า', 'พาราเซตามอล');
      await tapAction(tester, 'ยืนยัน');

      // Assert
      final sent = products.updated.single;
      expect(sent.nameEn, 'Paracetamol 500');
      expect(sent.drugInfo?.drugInteractions, ['warfarin']);
    });

    testWidgets('a name is trimmed before it is sent', (tester) async {
      await pumpEdit(tester);

      await enter(tester, 'ชื่อสินค้า', '  Ibuprofen  ');
      await tapAction(tester, 'ยืนยัน');

      expect(products.updated.single.name, 'Ibuprofen');
    });

    testWidgets('minimum stock that is not a whole number is refused',
        (tester) async {
      await pumpEdit(tester);

      for (final bad in ['1o', '5.5', '-3']) {
        setRaw(tester, 'สต็อกขั้นต่ำ', bad);
        await tapAction(tester, 'ยืนยัน');
        expect(find.textContaining('สต็อกขั้นต่ำต้อง'), findsOneWidget,
            reason: '"$bad" must show an error at the field');
      }
      setRaw(tester, 'สต็อกขั้นต่ำ', '');
      await tapAction(tester, 'ยืนยัน');
      expect(find.text('กรุณากรอกสต็อกขั้นต่ำ'), findsOneWidget);
      expect(products.updated, isEmpty);
    });

    testWidgets('the minimum stock field only takes digits', (tester) async {
      await pumpEdit(tester);

      await enter(tester, 'สต็อกขั้นต่ำ', '1o');
      expect(textOf(tester, 'สต็อกขั้นต่ำ'), '1');
      await enter(tester, 'สต็อกขั้นต่ำ', '-3');
      expect(textOf(tester, 'สต็อกขั้นต่ำ'), '3');
    });

    testWidgets('a valid minimum stock is saved as typed', (tester) async {
      await pumpEdit(tester);

      await enter(tester, 'สต็อกขั้นต่ำ', '12');
      await tapAction(tester, 'ยืนยัน');

      expect(products.updated.single.minStock, 12);
    });

    testWidgets('a refetch that arrives late keeps what was typed',
        (tester) async {
      products.gate = Completer<void>();
      useSize(tester, const Size(800, 1200));
      await tester.pumpWidget(app(ProductEditPage(
        product: nav.paracetamol(),
        onBack: () {},
        onEdit: () {},
        onRemove: () {},
      )));
      await tester.pump();
      await tester.pump();

      await enter(tester, 'ชื่อสินค้า', 'Changed');
      products.gate!.complete();
      await settle(tester);

      expect(textOf(tester, 'ชื่อสินค้า'), 'Changed');
      await tester.tap(find.text('ปิด'));
      await settle(tester);
      expect(find.text('ทิ้งการแก้ไข?'), findsOneWidget,
          reason: 'still dirty against the first baseline');
    });

    testWidgets('leaving an edited form asks first', (tester) async {
      var left = 0;
      useSize(tester, const Size(800, 1200));
      await tester.pumpWidget(app(ProductEditPage(
        product: nav.paracetamol(),
        onBack: () => left++,
        onEdit: () {},
        onRemove: () {},
      )));
      await settle(tester);

      await tester.tap(find.text('ปิด'));
      await settle(tester);
      expect(left, 1, reason: 'an untouched form leaves without asking');

      await enter(tester, 'ชื่อสินค้า', 'Changed');
      await tester.tap(find.text('ปิด'));
      await settle(tester);
      expect(find.text('ทิ้งการแก้ไข?'), findsOneWidget);
      expect(left, 1);

      await tester.tap(find.text('แก้ไขต่อ'));
      await settle(tester);
      expect(left, 1);
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useSize(tester, const Size(360, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(app(
        ProductEditPage(
          product: nav.paracetamol(),
          onBack: () {},
          onEdit: () {},
          onRemove: () {},
        ),
        textScale: 1.3,
      ));
      await settle(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('ProductAddPage', () {
    Future<void> pumpAdd(WidgetTester tester,
        {VoidCallback? onBack, double textScale = 1}) async {
      useSize(tester, const Size(800, 1400));
      await tester.pumpWidget(app(
        ProductAddPage(onBack: onBack ?? () {}, onAdd: () {}),
        textScale: textScale,
      ));
      await settle(tester);
    }

    Future<void> fill(
      WidgetTester tester, {
      String price = '30',
      String cost = '12',
    }) async {
      await enter(tester, 'ชื่อสินค้า', 'Gauze');
      await enter(tester, 'ชื่อหน่วยนับ', 'pc');
      await enter(tester, 'ราคาขายต่อหน่วย (ค่าเริ่มต้น)', price);
      await enter(tester, 'ราคาทุนต่อหน่วย (ค่าเริ่มต้น)', cost);
      await enter(tester, 'บาร์โค้ด', '940001');
    }

    testWidgets('typing a name shows no error under the fields not reached',
        (tester) async {
      await pumpAdd(tester);
      await enter(tester, 'ชื่อสินค้า', 'Gauze');

      expect(find.text('กรุณากรอกชื่อหน่วยนับ'), findsNothing);
      expect(find.textContaining('กรุณากรอกราคา'), findsNothing);
      expect(find.textContaining('กรุณากรอก'), findsNothing);
    });

    testWidgets('the status starts as shown in the shop and is sent',
        (tester) async {
      await pumpAdd(tester);

      await fill(tester);
      await tapAction(tester, 'เพิ่มสินค้า');

      expect(find.text('แสดงหน้าร้าน'), findsOneWidget);
      expect(products.created.single.status, 'Active');
    });

    testWidgets('a price of 0 or blank is refused', (tester) async {
      await pumpAdd(tester);

      await fill(tester, price: '0');
      await tapAction(tester, 'เพิ่มสินค้า');
      expect(find.text('ราคาขายต่อหน่วยต้องมากกว่า 0'), findsOneWidget);

      await fill(tester, price: '');
      await tapAction(tester, 'เพิ่มสินค้า');
      expect(find.text('กรุณากรอกราคาขายต่อหน่วย'), findsOneWidget);
      expect(products.created, isEmpty);
    });

    for (final blank in ['', '0']) {
      testWidgets('a cost of "$blank" is allowed and sent as 0',
          (tester) async {
        await pumpAdd(tester);

        await fill(tester, cost: blank);
        await tapAction(tester, 'เพิ่มสินค้า');

        expect(find.text('กรุณากรอกราคาทุนต่อหน่วย'), findsNothing);
        expect(products.created.single.costPrice, 0);
      });
    }

    testWidgets('decimal price and cost are allowed', (tester) async {
      await pumpAdd(tester);

      await fill(tester, price: '12.5', cost: '0.75');
      await tapAction(tester, 'เพิ่มสินค้า');

      expect(products.created.single.price, 12.5);
      expect(products.created.single.costPrice, 0.75);
    });

    testWidgets('a blank minimum stock is 0, a bad one is refused',
        (tester) async {
      await pumpAdd(tester);
      await fill(tester);
      setRaw(tester, 'สต็อกขั้นต่ำ', '1o');
      await tapAction(tester, 'เพิ่มสินค้า');
      expect(find.textContaining('สต็อกขั้นต่ำต้อง'), findsOneWidget);
      expect(products.created, isEmpty);

      setRaw(tester, 'สต็อกขั้นต่ำ', '');
      await tapAction(tester, 'เพิ่มสินค้า');
      expect(products.created.single.minStock, 0);
    });

    testWidgets('the generate button fills the barcode', (tester) async {
      await pumpAdd(tester);

      await tester.ensureVisible(find.byTooltip('สร้างบาร์โค้ด'));
      await tester.tap(find.byTooltip('สร้างบาร์โค้ด'));
      await settle(tester);

      expect(textOf(tester, 'บาร์โค้ด'), 'SN-777');
    });

    testWidgets('leaving an edited form asks first', (tester) async {
      var left = 0;
      await pumpAdd(tester, onBack: () => left++);

      await tester.tap(find.text('ปิด'));
      await settle(tester);
      expect(left, 1);

      await enter(tester, 'ชื่อสินค้า', 'Gauze');
      await tester.tap(find.text('ปิด'));
      await settle(tester);
      expect(find.text('ทิ้งการแก้ไข?'), findsOneWidget);
      expect(left, 1);

      await tester.tap(find.text('ทิ้ง'));
      await settle(tester);
      expect(left, 2);
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useSize(tester, const Size(360, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(app(
        ProductAddPage(onBack: () {}, onAdd: () {}),
        textScale: 1.3,
      ));
      await settle(tester);

      expect(tester.takeException(), isNull);
    });
  });
}

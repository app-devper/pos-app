// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/receive/receive_item.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/receive/manage/receive_item_dialog.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_item_picker_view_model.dart';
import '../../../support/app_languages.dart';
import '../../../support/form_harness.dart';

class PickerCatalogue implements ProductRepository {
  final List<Product> products;

  PickerCatalogue(this.products);

  @override
  Future<List<Product>> getProducts() async => products;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Product pickerProduct(String id, String name, double cost) => Product(
      id: id,
      name: name,
      price: 10,
      costPrice: cost,
      unit: 'ชิ้น',
      quantity: 0,
      soldFirst: 0,
      serialNumber: '',
      status: productStatusActive,
      category: 'General',
      minStock: 0,
      createdDate: '',
      units: [
        ProductUnit(
          id: 'unit-$id',
          productId: id,
          costPrice: cost,
          unit: 'ชิ้น',
          size: 1,
          barcode: '',
          volume: 0,
          volumeUnit: '',
        ),
      ],
      prices: const [],
      stocks: const [],
    );

/// Opens the dialog for a page that knows [pageProducts], its picker
/// searching [catalogue]; returns what the dialog hands back, once closed.
Future<ReceiveItem? Function()> _openDialog(WidgetTester tester,
    {required List<Product> pageProducts,
    required List<Product> catalogue}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  sl.registerFactory(() =>
      StockCountItemPickerViewModel(productRepo: PickerCatalogue(catalogue)));
  ReceiveItem? added;
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            added = await ReceiveItemDialog.show(context,
                receiveId: 'r1', products: pageProducts);
          },
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return () => added;
}

/// Picks [name] in the product picker, found by searching [query].
Future<void> _pick(WidgetTester tester, String query, String name) async {
  await tester.tap(find.widgetWithText(TextFormField, 'สินค้า'));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.widgetWithText(TextField, 'ค้นหาสินค้า...'), query);
  await tester.pump();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Fills the rest of the line and adds it.
Future<void> _completeLine(WidgetTester tester) async {
  await tester.enterText(
      find.widgetWithText(TextFormField, 'จำนวน (ชิ้น)'), '5');
  await tester.enterText(find.widgetWithText(TextFormField, 'เลขล็อต'), 'L1');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'วันหมดอายุ'), '31/01/2030');
  await tester.tap(find.widgetWithText(TextButton, 'ยืนยัน'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() async => sl.reset());

  testWidgets(
      'a product the picker found but the page had not loaded is still chosen',
      (tester) async {
    // Arrange: the page's list predates the product the picker loads
    final added = await _openDialog(tester, pageProducts: [
      pickerProduct('p1', 'Paracetamol', 5)
    ], catalogue: [
      pickerProduct('p1', 'Paracetamol', 5),
      pickerProduct('p3', 'Cetirizine', 4.25),
    ]);

    // Act
    await _pick(tester, 'ceti', 'Cetirizine');

    // Assert: the field names it and the cost is prefilled
    expect(find.widgetWithText(TextFormField, 'Cetirizine'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '4.25'), findsOneWidget);

    // Act
    await _completeLine(tester);

    // Assert
    expect(added()?.productId, 'p3');
    expect(added()?.product?.name, 'Cetirizine');
    expect(added()?.costPrice, 4.25);
  });

  testWidgets(
      'a receipt line picks its product through the search and the cost '
      'follows', (tester) async {
    // Arrange
    final catalogue = [
      pickerProduct('p1', 'Paracetamol', 5),
      pickerProduct('p2', 'Ibuprofen', 7.5),
    ];
    final added = await _openDialog(tester,
        pageProducts: catalogue, catalogue: catalogue);

    // Act: open the picker from the product field, search, choose
    await _pick(tester, 'ibu', 'Ibuprofen');

    // Assert: the field names it and the cost is prefilled
    expect(find.widgetWithText(TextFormField, 'Ibuprofen'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '7.5'), findsOneWidget);

    // Act: the rest of the line, then add it
    await _completeLine(tester);

    // Assert
    expect(added()?.productId, 'p2');
    expect(added()?.costPrice, 7.5);
    expect(added()?.quantity, 5);
  });

  testWidgets('the fields of a receipt line are one md gap apart',
      (tester) async {
    // Arrange
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];

    // Act
    await _openDialog(tester, pageProducts: catalogue, catalogue: catalogue);

    // Assert
    final fields = [
      'สินค้า',
      'จำนวน (หน่วยหลัก)',
      'ต้นทุนต่อหน่วย',
      'เลขล็อต',
      'วันหมดอายุ',
    ].map(formField).toList();
    for (var i = 1; i < fields.length; i++) {
      final gap = tester.getTopLeft(fields[i]).dy -
          tester.getBottomLeft(fields[i - 1]).dy;
      expect(gap, AppSpacing.md, reason: 'between field ${i - 1} and $i');
    }
  });

  testWidgets('the expiry is chosen with the date picker', (tester) async {
    // Arrange
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];
    await _openDialog(tester, pageProducts: catalogue, catalogue: catalogue);

    // Act
    await tester.tap(find.byTooltip('เลือกวันหมดอายุ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Assert: today, as DD/MM/YYYY, like the lot form
    final text = tester.widget<TextField>(formField('วันหมดอายุ')).controller!;
    expect(text.text, DateFormat('dd/MM/yyyy').format(DateTime.now()));
  });

  testWidgets('a mistyped or impossible expiry is refused at its field',
      (tester) async {
    // Arrange
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];
    final added = await _openDialog(tester,
        pageProducts: catalogue, catalogue: catalogue);
    await _pick(tester, 'para', 'Paracetamol');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'จำนวน (ชิ้น)'), '5');
    await tester.enterText(find.widgetWithText(TextFormField, 'เลขล็อต'), 'L1');

    // Act: blank
    await tester.tap(find.widgetWithText(TextButton, 'ยืนยัน'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('กรุณากรอกวันหมดอายุ'), findsOneWidget);

    // Act: a day that does not exist
    await tester.enterText(
        find.widgetWithText(TextFormField, 'วันหมดอายุ'), '31/02/2030');
    await tester.tap(find.widgetWithText(TextButton, 'ยืนยัน'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('รูปแบบวันที่ไม่ถูกต้อง'), findsOneWidget);
    expect(added(), isNull);
  });

  testWidgets('a tap outside does not close the dialog', (tester) async {
    // Arrange
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];
    await _openDialog(tester, pageProducts: catalogue, catalogue: catalogue);

    // Act
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(ReceiveItemDialog), findsOneWidget);
  });

  testWidgets('no overflow with the keyboard up and large text',
      (tester) async {
    // Arrange
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];
    await _openDialog(tester, pageProducts: catalogue, catalogue: catalogue);
    useKeyboardPhone(tester);
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(find.widgetWithText(TextFormField, 'เลขล็อต'), 'L');
    await tester.pumpAndSettle();

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a wide screen the dialog is at most 640 px wide',
      (tester) async {
    // Arrange / Act
    final catalogue = [pickerProduct('p1', 'Paracetamol', 5)];
    await _openDialog(tester, pageProducts: catalogue, catalogue: catalogue);

    // Assert
    expect(tester.getSize(find.byType(AppFormDialogBody)).width,
        lessThanOrEqualTo(640));
  });
}

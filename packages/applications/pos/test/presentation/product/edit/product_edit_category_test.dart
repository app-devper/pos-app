// The edit form's ประเภทสินค้า: the shop's categories from pos-api (owner,
// 2026-12-21), which may arrive while the form is open, and a product whose
// category the shop has since deleted.

// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/category_catalogue.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/edit/product_edit_page.dart';
import 'package:pos/presentation/product/edit/product_edit_view_model.dart';

/// Hands the product back when [loaded] completes.
class _Catalogue implements ProductRepository {
  final loaded = Completer<Product>();

  @override
  Future<Product?> getLocalProductById(String productId) => loaded.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Product _product(String category) => Product(
      id: 'p1',
      name: 'Paracetamol',
      unit: 'ชิ้น',
      status: productStatusActive,
      category: category,
      createdDate: '',
      units: [
        ProductUnit(
          id: 'u1',
          productId: 'p1',
          costPrice: 5,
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

Category _category(String value, String name, {bool isDefault = false}) =>
    Category(
        id: value,
        name: name,
        value: value,
        description: '',
        isDefault: isDefault,
        requireCustomerOrder: false);

/// Opens the form for [product]; the product arrives when the test
/// completes the returned repository's [_Catalogue.loaded].
Future<_Catalogue> _openForm(WidgetTester tester, Product product) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = _Catalogue();
  sl.registerFactory(() => ProductEditViewModel(productRepo: repo));
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: [CommonLocalizationsDelegate()],
    home: Scaffold(
      body: ProductEditPage(
        product: product,
        onBack: () {},
        onEdit: () {},
        onRemove: () {},
      ),
    ),
  ));
  return repo;
}

Finder _categoryField() =>
    find.byWidgetPredicate((w) => w is DropdownButtonFormField<ItemType>);

void main() {
  tearDown(() async {
    categoryCatalogue.update(const []);
    await sl.reset();
  });

  testWidgets('categories that arrive while the form loads are its choices',
      (tester) async {
    // Arrange
    final product = _product('MEDICINE');
    final repo = await _openForm(tester, product);

    // Act
    categoryCatalogue.update([
      _category('NONE', 'ไม่ระบุ', isDefault: true),
      _category('MEDICINE', 'ยาของร้าน'),
    ]);
    repo.loaded.complete(product);
    await tester.pumpAndSettle();

    // Assert
    expect(tester.takeException(), isNull);
    expect(
        find.descendant(
            of: _categoryField(), matching: find.text('ยาของร้าน')),
        findsOneWidget);
  });

  testWidgets('a category the shop deleted stays the product\'s on its form',
      (tester) async {
    // Arrange
    categoryCatalogue.update([_category('NONE', 'ไม่ระบุ', isDefault: true)]);
    final product = _product('GONE');

    // Act
    final repo = await _openForm(tester, product);
    repo.loaded.complete(product);
    await tester.pumpAndSettle();

    // Assert
    expect(find.descendant(of: _categoryField(), matching: find.text('GONE')),
        findsOneWidget);
  });
}

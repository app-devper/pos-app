// A 1024 px screen (a tablet held sideways, a small laptop) is a till with a
// scanner: the search field takes the cursor, and the grid has room for
// full cards and the catalogue figures.

import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/presentation/home/main/cart_page.dart';
import 'package:pos/presentation/home/main/product_card.dart';

import '../../../support/app_fonts.dart';
import '../../../support/app_languages.dart';
import 'cart_page_sale_test.dart' show registerSellingScreen;

Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  registerSellingScreen('OD_1');
  await tester.pumpWidget(MaterialApp(
    theme: CustomTheme.mainTheme,
    localizationsDelegates: const [thaiLanguages],
    home: const Scaffold(body: CartPage()),
  ));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

bool _searchHasFocus(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus;

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  for (final size in [const Size(1024, 768), const Size(768, 1024)]) {
    testWidgets('at $size the search field takes the cursor for a scanner',
        (tester) async {
      await _open(tester, size);

      expect(_searchHasFocus(tester), isTrue);
    });
  }

  testWidgets('a typed search has a clear button that empties it',
      (tester) async {
    await _open(tester, const Size(1024, 768));
    expect(find.byTooltip('ล้างคำค้น'), findsNothing);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    await tester.tap(find.byTooltip('ล้างคำค้น'));
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
    expect(_searchHasFocus(tester), isTrue,
        reason: 'the next scan still lands in the field');
  });

  testWidgets('at 1024 px the grid shows full cards and the figures',
      (tester) async {
    await _open(tester, const Size(1024, 768));

    expect(tester.widget<ProductCard>(find.byType(ProductCard).first).compact,
        isFalse);
    expect(find.byType(FigureTile), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(390, 844), const Size(844, 390)]) {
    testWidgets('a phone at $size still keeps the keyboard down',
        (tester) async {
      await _open(tester, size);

      expect(_searchHasFocus(tester), isFalse);
    });
  }
}

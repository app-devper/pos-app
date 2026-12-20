// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/product/expired/products_expire_ui_model.dart';
import 'package:pos/presentation/product/expired/products_expired_page.dart';
import 'package:pos/presentation/product/expired/products_expired_view_model.dart';
import '../../../support/app_fonts.dart';
import '../../../support/main_screens.dart';
import '../../../support/readable_options.dart';
import 'products_expired_view_model_test.dart' as expired;

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  testWidgets('each expiry range is a readable option on the web',
      (tester) async {
    // Arrange
    final semantics = tester.ensureSemantics();
    sl.registerFactory<ProductsExpiredViewModel>(
        () => expired.buildViewModel(expired.FakeProductRepository()));
    useViewSize(tester, phoneSize);
    await showScreen(tester, const ProductsExpiredPage(), isDialog: false);

    expect(closedDropdownName(tester, find.byType(DropdownButton<Range>)),
        contains('ใกล้หมดอายุ180วัน'));

    // Act
    await tester.tap(find.byType(DropdownButton<Range>));
    await tester.pumpAndSettle();

    // Assert
    for (final name in ['หมดอายุแล้ว90วัน', 'ใกล้หมดอายุ30วัน']) {
      expect(hasReadableOption(tester, name), isTrue,
          reason: 'no node reads "$name" alone');
    }
    semantics.dispose();
  });
}

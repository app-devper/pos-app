// A cart line laid out in the app's fonts at the widths the cart gets: the
// phone's whole width, the tablet's 340 px panel and the desktop's 400 px,
// in a phone's density and the desktop's (compact).

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/home/main/cart_widget.dart';
import '../../../support/app_fonts.dart';
import '../../../support/app_languages.dart';

const _name = 'พาราเซตามอล 500 มก. แผงละ 10 เม็ด';

Widget _host(double width, {required double discount, List<String>? taps}) =>
    MaterialApp(
      theme: CustomTheme.mainTheme,
      localizationsDelegates: const [thaiLanguages],
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: CartOrderItem(
              title: _name,
              quantity: 12,
              price: 1234.5,
              unit: 'แผง',
              discount: discount,
              priceDetail: 'ราคาหน้าร้าน',
              allowOversell: false,
              onRemove: () => taps?.add('remove'),
              onAdd: () => taps?.add('add'),
              onEdit: () => taps?.add('edit'),
              onEditPrice: () {},
              onToggleOversell: () => taps?.add('oversell'),
            ),
          ),
        ),
      ),
    );

/// A phone's touch density and the desktop's compact one.
final _densities =
    TargetPlatformVariant(const {TargetPlatform.android, TargetPlatform.macOS});

void main() {
  setUpAll(loadAppFonts);

  for (final width in [phoneSize.width, 340.0, 400.0]) {
    for (final discount in [0.0, 100.0]) {
      testWidgets(
          'a cart line fits its price column at $width px, '
          'discount $discount', (tester) async {
        // Arrange
        useViewSize(tester, phoneSize);

        // Act
        await tester.pumpWidget(_host(width, discount: discount));

        // Assert
        expect(tester.takeException(), isNull);
        final total = discount > 0 ? '฿13,614.00' : '฿14,814.00';
        expectInside(tester, find.text(total), find.byType(ListTile));
      }, variant: _densities);
    }
  }

  // Finding 29, found by the accessibility walk: on a 360 px phone the cart
  // is the screen less its 51 px cart slots, 309 px, and the line's 288 px
  // of buttons and price left its 40 px of padding and the product name no
  // room. A cart that narrow puts the quantity controls on a row of their
  // own, under the name, unit and price.
  for (final width in [309.0, 400.0]) {
    testWidgets(
        'a $width px cart line says what its controls are: a labelled '
        'oversell switch, a quantity chip, a neutral minus', (tester) async {
      // Arrange
      useViewSize(tester, phoneSize);

      // Act
      await tester.pumpWidget(_host(width, discount: 0));

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text('ขายเกินสต็อก'), findsOneWidget);
      final quantity = tester.widget<Text>(find.text('12x'));
      expect(quantity.style?.decoration, isNot(TextDecoration.underline));
      final chip = tester.widget<Container>(find
          .ancestor(of: find.text('12x'), matching: find.byType(Container))
          .first);
      expect((chip.decoration as BoxDecoration?)?.border, isNotNull);
      final minus = tester.widget<Icon>(find.byIcon(Icons.remove));
      final colors = AppColors.light;
      expect(minus.color, colors.textPrimary);
    });
  }

  testWidgets('a cart line fits the 309 px cart of a 360 px phone',
      (tester) async {
    // Arrange
    useViewSize(tester, phoneSize);

    // Act
    await tester.pumpWidget(_host(phoneSize.width - 51, discount: 0));

    // Assert
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text(_name)).width, greaterThan(0));
  }, variant: _densities);

  // The carts the app builds: a 360 px phone's, the tablet's and the
  // desktop's. A 480 px cart keeps the one-row line.
  for (final width in [phoneSize.width - 51, 340.0, 400.0]) {
    testWidgets('a $width px cart line lays out the whole product name',
        (tester) async {
      // Arrange
      useViewSize(tester, phoneSize);

      // Act
      await tester.pumpWidget(_host(width, discount: 0));

      // Assert
      expect(tester.takeException(), isNull);
      final name = tester.renderObject<RenderParagraph>(find.text(_name));
      expect(name.didExceedMaxLines, isFalse,
          reason: 'the name is cut short in ${name.size}');
      expectInside(tester, find.text(_name), find.byType(CartOrderItem));
    }, variant: _densities);

    testWidgets('every control of a $width px cart line keeps its name',
        (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      useViewSize(tester, phoneSize);

      // Act
      await tester.pumpWidget(_host(width, discount: 0));

      // Assert
      for (final label in [
        '12x $_name แผง ฿14,814.00 ราคาหน้าร้าน',
        'ลดจำนวน $_name แผง',
        '12x แก้ไขจำนวน $_name แผง',
        'เพิ่มจำนวน $_name แผง',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      expect(find.byTooltip('อนุญาตขายเกินสต็อก $_name แผง'), findsOneWidget);
      semantics.dispose();
    }, variant: _densities);

    testWidgets('each button of a $width px cart line can be tapped',
        (tester) async {
      // Arrange
      final taps = <String>[];
      useViewSize(tester, phoneSize);
      await tester.pumpWidget(_host(width, discount: 0, taps: taps));

      // Act
      for (final label in [
        'ลดจำนวน $_name แผง',
        '12x แก้ไขจำนวน $_name แผง',
        'เพิ่มจำนวน $_name แผง',
      ]) {
        await tester.tap(find.bySemanticsLabel(label));
      }
      await tester.tap(find.byTooltip('อนุญาตขายเกินสต็อก $_name แผง'));

      // Assert
      expect(taps, ['remove', 'edit', 'add', 'oversell']);
    }, variant: _densities);
  }

  testWidgets('a 520 px cart line keeps its buttons beside the name',
      (tester) async {
    // Arrange
    useViewSize(tester, desktopSize);

    // Act
    await tester.pumpWidget(_host(520, discount: 0));

    // Assert
    expect(tester.takeException(), isNull);
    final name = tester.getRect(find.text(_name));
    final add = tester.getRect(find.bySemanticsLabel('เพิ่มจำนวน $_name แผง'));
    expect(add.center.dy, closeTo(name.center.dy, 12),
        reason: 'the buttons are on the name\'s row');
  }, variant: _densities);
}

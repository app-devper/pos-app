// The layout sweep: every main screen and dialog the widget tests already
// know how to build (and the จัดการ screens of manage_screens.dart), laid out in the app's fonts and theme on a phone
// (360×640) and a desktop (1400×900). Any overflow, or any other error the
// framework reports, fails that screen's test.
//
// It reuses the other tests' fakes; a screen with none is not here (see the
// layout section of docs/e2e-findings.md for what that leaves out).

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import '../support/app_fonts.dart';
import '../support/main_screens.dart';
import '../support/manage_screens.dart';

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  for (final size in [phoneSize, desktopSize]) {
    for (final (screens, isDialog) in [
      (mainPages, false),
      (manageScreens, false),
      (mainDialogs, true)
    ]) {
      for (final MapEntry(key: name, value: build) in screens.entries) {
        testWidgets('$name lays out without overflow at $size', (tester) async {
          // Arrange
          useViewSize(tester, size);

          // Act
          await showScreen(tester, build(), isDialog: isDialog);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  // The redesign's sweep: the phones and the tablet between the two sizes
  // above, the dark theme, and a large text size, each a variant of every
  // screen. A screen that overflows in any of them fails here.
  final variants = <({String name, Size size, bool dark, double scale})>[
    (name: '390x844', size: const Size(390, 844), dark: false, scale: 1),
    (name: '768x1024', size: const Size(768, 1024), dark: false, scale: 1),
    (name: 'phone dark', size: phoneSize, dark: true, scale: 1),
    (name: 'desktop dark', size: desktopSize, dark: true, scale: 1),
    (name: 'phone at 1.3x text', size: phoneSize, dark: false, scale: 1.3),
    (name: 'desktop at 1.3x text', size: desktopSize, dark: false, scale: 1.3),
  ];
  for (final variant in variants) {
    for (final (screens, isDialog) in [
      (mainPages, false),
      (manageScreens, false),
      (mainDialogs, true)
    ]) {
      for (final MapEntry(key: name, value: build) in screens.entries) {
        testWidgets('$name lays out without overflow, ${variant.name}',
            (tester) async {
          // Arrange
          useViewSize(tester, variant.size);
          tester.platformDispatcher.textScaleFactorTestValue = variant.scale;
          addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue);

          // Act
          await showScreen(tester, build(),
              isDialog: isDialog, dark: variant.dark);

          // Assert
          final error = tester.takeException();
          expect(error, isNull);
        });
      }
    }
  }

  // The dialogs on a phone held sideways, the shortest screen: they must fit
  // or scroll.
  for (final MapEntry(key: name, value: build) in mainDialogs.entries) {
    testWidgets('$name lays out without overflow at $landscapePhoneSize',
        (tester) async {
      // Arrange
      useViewSize(tester, landscapePhoneSize);

      // Act
      await showScreen(tester, build(), isDialog: true);

      // Assert
      expect(tester.takeException(), isNull);
    });
  }

  // The product detail, each tab opened by its name.
  for (final size in [phoneSize, desktopSize]) {
    for (final tab in productDetailTabs) {
      testWidgets(
          'the product detail\'s $tab tab lays out without overflow '
          'at $size', (tester) async {
        // Arrange
        useViewSize(tester, size);
        await showScreen(tester, productDetail(), isDialog: false);

        // Act
        await tester.tap(find.bySemanticsIdentifier(tab));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  }
}

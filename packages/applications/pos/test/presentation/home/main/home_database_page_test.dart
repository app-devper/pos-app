// The จัดการ menu: its titles come from the app's strings, so the English
// build is English and the Thai one keeps the titles robots match.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/home/main/home_database_page.dart';
import '../../../support/app_languages.dart';

Future<void> _openMenu(WidgetTester tester, {required bool thai}) =>
    tester.pumpWidget(MaterialApp(
      localizationsDelegates: [thai ? thaiLanguages : englishLanguages],
      home: const Scaffold(body: HomeDatabasePage()),
    ));

void main() {
  testWidgets('the menu is titled in Thai', (tester) async {
    // Act
    await _openMenu(tester, thai: true);

    // Assert
    for (final title in [
      'ร้านค้าของฉัน',
      'จัดการลูกค้า',
      'จัดการผู้ใช้งาน',
      'ใบรับสินค้า',
      'นับสต็อก',
      'ร้านขายสินค้า',
      'ประเภทสินค้า',
      'สินค้าหมดอายุ',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
  });

  testWidgets('the menu is titled in English', (tester) async {
    // Act
    await _openMenu(tester, thai: false);

    // Assert
    for (final title in [
      'My store',
      'Customers',
      'Users',
      'Goods receipts',
      'Stock counts',
      'Suppliers',
      'Categories',
      'Expiring stock',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('ใบรับสินค้า'), findsNothing);
  });

  Future<void> openAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: CustomTheme.mainTheme,
      localizationsDelegates: const [thaiLanguages],
      home: const Scaffold(body: HomeDatabasePage()),
    ));
  }

  List<double> rowsOf(WidgetTester tester) => {
        for (final card in find.byType(AppCard).evaluate())
          tester.getTopLeft(find.byWidget(card.widget)).dy,
      }.toList();

  testWidgets('each entry is a card with a line saying what it holds',
      (tester) async {
    await openAt(tester, const Size(1280, 800));

    expect(find.byType(AppCard), findsNWidgets(8));
    for (final (title, line) in [
      ('ร้านค้าของฉัน', 'ชื่อ ที่อยู่ และเลขภาษีบนใบเสร็จ'),
      ('จัดการลูกค้า', 'รายชื่อและข้อมูลลูกค้า'),
      ('จัดการผู้ใช้งาน', 'บัญชีพนักงานและสิทธิ์'),
      ('ใบรับสินค้า', 'รับสินค้าเข้าสต็อก'),
      ('นับสต็อก', 'ตรวจนับสต็อกจริง'),
      ('ร้านขายสินค้า', 'ร้านที่สั่งซื้อสินค้าเข้า'),
      ('ประเภทสินค้า', 'จัดกลุ่มสินค้า'),
      ('สินค้าหมดอายุ', 'ล็อตที่หมดอายุหรือใกล้หมด'),
    ]) {
      final card = find.ancestor(
          of: find.text(title), matching: find.byType(AppCard));
      expect(find.descendant(of: card, matching: find.text(line)),
          findsOneWidget,
          reason: title);
    }
  });

  testWidgets('a wide screen lays the cards four to a row, a phone two',
      (tester) async {
    await openAt(tester, const Size(1280, 800));
    expect(rowsOf(tester), hasLength(2));

    await openAt(tester, const Size(390, 844));
    expect(rowsOf(tester), hasLength(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card is one button named by its title alone',
      (tester) async {
    await openAt(tester, const Size(390, 844));
    final card = find.ancestor(
        of: find.text('จัดการลูกค้า'), matching: find.byType(AppCard));

    final node = tester.getSemantics(card);
    // Named by its title alone, with no hint: Android and the web join a
    // hint to the name, and the end-to-end flows find the card by its
    // title exactly.
    expect(node.label, 'จัดการลูกค้า');
    expect(node.hint, isEmpty);
    expect(node.flagsCollection.isButton, isTrue);
  });

  testWidgets('a 360 px phone at a large text size overflows nothing',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openAt(tester, const Size(360, 640));

    expect(tester.takeException(), isNull);
  });
}

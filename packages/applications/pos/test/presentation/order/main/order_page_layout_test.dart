// The bills list's frame: its title matches the tab, a wide list has
// column headings, and a phone gives the date range a row of its own.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/order/main/order_list_tile.dart';
import 'package:pos/presentation/order/main/order_page.dart';
import 'package:pos/presentation/order/main/order_ui_model.dart';
import 'package:pos/presentation/order/main/order_view_model.dart';
import '../../../support/app_fonts.dart';
import '../../../support/app_languages.dart';
import 'order_view_model_test.dart' as bills;

Future<void> _open(WidgetTester tester, Size size) async {
  useViewSize(tester, size);
  sl.registerFactory(() => OrderViewModel(
        orderRepo: bills.FakeOrderRepository(orders: [
          bills.order('1', 'Cash', total: 5),
          bills.order('2', 'Cash', total: 1234567),
        ]),
        getRoleUseCase:
            GetRoleUseCase(bills.FakeLoginRepository(role: 'ADMIN')),
      ));
  await tester.pumpWidget(MaterialApp(
    theme: CustomTheme.mainTheme,
    localizationsDelegates: const [thaiLanguages],
    home: const Scaffold(body: OrderPage()),
  ));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  testWidgets('the title is the tab\'s name, รายการขาย', (tester) async {
    await _open(tester, phoneSize);

    expect(find.text('รายการขาย'), findsOneWidget);
    expect(find.text('สรุปรายการ'), findsNothing);
  });

  testWidgets('a wide list heads its columns, above the first row',
      (tester) async {
    await _open(tester, desktopSize);

    for (final heading in [
      'เลขที่บิล',
      'เวลา · ลูกค้า',
      'ต้นทุน · กำไร',
      'ยอดเงิน'
    ]) {
      expect(find.text(heading), findsOneWidget, reason: heading);
    }
    expect(
        tester.getRect(find.text('ยอดเงิน')).bottom,
        lessThanOrEqualTo(
            tester.getRect(find.byType(OrderListTile).first).top));
  });

  testWidgets('the headings sit over their columns, whatever the amounts',
      (tester) async {
    await _open(tester, desktopSize);

    final heading = tester.getRect(find.text('เวลา · ลูกค้า')).left;
    for (final tile in find.byType(OrderListTile).evaluate()) {
      final time = find.descendant(
          of: find.byWidget(tile.widget),
          matching: find.byWidgetPredicate(
              (w) => w is Text && (w.data ?? '').contains('ลูกค้า')));
      expect(tester.getRect(time.first).left, closeTo(heading, 1));
    }
  });

  testWidgets('a phone has no column headings', (tester) async {
    await _open(tester, phoneSize);

    expect(find.text('เลขที่บิล'), findsNothing);
  });

  testWidgets('a phone puts the date range on a row under the pills',
      (tester) async {
    await _open(tester, const Size(360, 800));

    final pills = tester.getRect(find.byType(FilterPills<String>));
    final range = tester.getRect(find.byType(DropdownButton<Range>));
    expect(range.top, greaterThanOrEqualTo(pills.bottom));
  });
}

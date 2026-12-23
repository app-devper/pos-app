// A product's สต็อก tab, lot by lot: add a lot, change it, set what it holds
// (ปรับจำนวนคงเหลือ), put the lots in order (จัดเรียงสต็อก) and delete one.
// The detail is open on the สต็อก tab, on a wide screen.

// Flutter imports:
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/decimal_input.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/product/main/product_detail_widget.dart';
import 'package:pos/presentation/product/main/product_stock_card.dart';
import 'package:pos/presentation/product/stock/product_stock_sequence_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_widget.dart';
import '../pump.dart';
import 'form_driver.dart';
import 'product_robot.dart';
import 'shell_robot.dart';

final _detail = find.byType(ProductDetailWidget);
final _lotDialog = find.byType(ProductStockWidget);
final _keypad = find.byType(DecimalInput);
final _sequenceDialog = find.byType(ProductStockSequenceWidget);

class StockLotRobot {
  StockLotRobot(this.products);

  final ProductRobot products;

  WidgetTester get tester => products.tester;

  ShellRobot get shell => products.shell;

  FormDriver get form => products.form;

  /// The lot [lot]'s number on the tab.
  Finder lotRow(String lot) => _inDetail(find.text(lot));

  /// A text anywhere on the detail, such as a lot's price `฿30.00`.
  Finder shows(String text) => _inDetail(find.text(text));

  /// The card's 'เพิ่มสต็อก' (the card of [unit], when the product has
  /// several): [quantity] of lot [lot] expiring [expiry] (DD/MM/YYYY),
  /// imported today at the unit's price and cost.
  Future<void> addLot(
      {required int quantity,
      required String lot,
      required String expiry,
      String? unit}) async {
    final card = unit == null
        ? _detail
        : find.byWidgetPredicate(
            (w) => w is ProductStockCard && w.unit.unit == unit);
    await tester.tap(find
        .descendant(
            of: card, matching: find.widgetWithText(TextButton, 'เพิ่มสต็อก'))
        .hitTestable());
    await tester.pump();
    await pumpUntilFound(tester, _lotDialog.hitTestable());
    await form.enter('จำนวนที่นำเข้า', '$quantity', within: _lotDialog);
    await form.enter('หมายเลขล็อต', lot, within: _lotDialog);
    await form.enter('วันหมดอายุ', expiry, within: _lotDialog);
    await _confirm(_lotDialog);
    await pumpUntilFound(tester, lotRow(lot));
  }

  /// The lot's 'แก้ไข': its selling price becomes [price].
  Future<void> changeLotPrice(String lot, double price) async {
    await _openLot(lot);
    await form.enter('ราคาขายต่อหน่วย', price.toStringAsFixed(0),
        within: _lotDialog);
    await _confirm(_lotDialog);
    await pumpUntilFound(tester, shows('฿${price.toStringAsFixed(2)}'));
  }

  /// The lot's on-hand figure: the keypad, [quantity] and 'ยืนยัน'.
  Future<void> setOnHand(String lot, int quantity) async {
    final onHand = _inDetail(find.byWidgetPredicate((w) =>
        w is Text &&
        (w.semanticsLabel?.endsWith('ปรับจำนวนคงเหลือ ล็อต $lot') ?? false)));
    expect(onHand, findsOneWidget, reason: 'lot $lot on the stock tab');
    await tester.tap(onHand);
    await tester.pump();
    await pumpUntilFound(tester, _keypad.hitTestable());
    for (final c in '$quantity'.split('')) {
      await tester.tap(find
          .descendant(of: _keypad, matching: find.byKey(Key('btn_$c')))
          .hitTestable());
      await tester.pump();
    }
    await _confirm(_keypad);
  }

  /// The rows of จัดเรียงสต็อก, top first, as its titles read.
  Future<List<String>> openSequence() async {
    await tester
        .tap(_inDetail(find.widgetWithText(TextButton, 'จัดเรียงสต็อก')));
    await tester.pump();
    await pumpUntilFound(tester, _sequenceDialog.hitTestable());
    return _sequenceTitles();
  }

  List<String> _sequenceTitles() => [
        for (final tile in tester.widgetList<ListTile>(find.descendant(
            of: _sequenceDialog, matching: find.byType(ListTile))))
          (tile.title as Text).data ?? '',
      ];

  /// In จัดเรียงสต็อก: drags the row at [from] to the top (a long press,
  /// as on a phone), then confirms.
  Future<void> moveToTopAndConfirm(int from) async {
    final rows = find.descendant(
        of: _sequenceDialog, matching: find.byType(ListTile));
    // Measured before the drag: a lifted row leaves the list.
    final start = tester.getCenter(rows.at(from));
    final distance = start.dy - tester.getTopLeft(rows.first).dy + 8;
    final gesture = await tester.startGesture(start);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 200));
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(Offset(0, -distance / 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
    await _confirm(_sequenceDialog);
  }

  /// The lot's 'แก้ไข', then 'ลบสต็อกสินค้า' and the confirm. pos-api
  /// deletes only a lot that holds nothing.
  Future<void> deleteLot(String lot) async {
    await _openLot(lot);
    final remove =
        find.descendant(of: _lotDialog, matching: find.text('ลบสต็อกสินค้า'));
    await tester.ensureVisible(remove);
    await tester.pump();
    await tester.tap(remove.hitTestable());
    await tester.pump();
    await shell.confirm();
    await form.awaitClosed(_lotDialog);
    await pumpUntilGone(tester, lotRow(lot));
  }

  Future<void> _openLot(String lot) async {
    final edit = _inDetail(find.byWidgetPredicate(
        (w) => w is Text && w.semanticsLabel == 'แก้ไขล็อต $lot'));
    expect(edit, findsOneWidget, reason: 'lot $lot on the stock tab');
    await tester.tap(edit);
    await tester.pump();
    await pumpUntilFound(tester, _lotDialog.hitTestable());
  }

  /// 'ยืนยัน' on the dialog [dialog]; returns once it closed and the detail
  /// shows no error.
  Future<void> _confirm(Finder dialog) async {
    await shell.tapTitleBarAction('ยืนยัน');
    await form.awaitClosed(dialog);
    await shell.expectScreenWithoutError(_detail);
  }

  Finder _inDetail(Finder finder) =>
      find.descendant(of: _detail, matching: finder).hitTestable();
}

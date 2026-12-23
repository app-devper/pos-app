// A product's หน่วยนับ tab: add a unit (with its selling price) and open a
// unit's form. The detail is open on the หน่วยนับ tab, on a wide screen.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/product/main/product_detail_widget.dart';
import 'package:pos/presentation/product/unit/product_unit_widget.dart';
import '../pump.dart';
import 'form_driver.dart';
import 'product_robot.dart';
import 'shell_robot.dart';

final _detail = find.byType(ProductDetailWidget);
final _unitForm = find.byType(ProductUnitWidget);

class UnitRobot {
  UnitRobot(this.products);

  final ProductRobot products;

  WidgetTester get tester => products.tester;

  ShellRobot get shell => products.shell;

  FormDriver get form => products.form;

  /// The unit [name]'s card on the tab.
  Finder unitCard(String name) => find
      .descendant(of: _detail, matching: find.widgetWithText(Card, name))
      .hitTestable();

  /// 'เพิ่มหน่วยนับ': a unit [name] of [size] base units, costing [cost],
  /// selling at [price] to ลูกค้าทั่วไป, scanned as [barcode].
  Future<void> add({
    required String name,
    required int size,
    required double cost,
    required double price,
    required String barcode,
  }) async {
    await tester.tap(find
        .descendant(
            of: _detail,
            matching: find.widgetWithText(TextButton, 'เพิ่มหน่วยนับ'))
        .hitTestable());
    await tester.pump();
    await pumpUntilFound(tester, _unitForm.hitTestable());
    await form.enter('ชื่อหน่วยนับ', name, within: _unitForm);
    await form.enter('ขนาดบรรจุ', '$size', within: _unitForm);
    await form.enter('ราคาทุนต่อหน่วย', _number(cost), within: _unitForm);
    await form.enter('ราคาขายต่อหน่วย', _number(price), within: _unitForm);
    await form.enter('บาร์โค้ด', barcode, within: _unitForm);
    await shell.tapTitleBarAction('ยืนยัน');
    await form.awaitClosed(_unitForm);
    await shell.expectScreenWithoutError(_detail);
    await pumpUntilFound(tester, unitCard(name));
  }

  /// The unit [name]'s 'แก้ไข', until its form shows.
  Future<void> openForm(String name) async {
    final edit = find.descendant(
        of: unitCard(name), matching: find.widgetWithText(InkWell, 'แก้ไข'));
    await tester.tap(edit.hitTestable().first);
    await tester.pump();
    await pumpUntilFound(tester, _unitForm.hitTestable());
  }

  /// Whether the open unit form lets [label] be typed into.
  bool canType(String label) =>
      !tester.widget<TextField>(form.field(label, within: _unitForm)).readOnly;

  static String _number(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : '$value';
}

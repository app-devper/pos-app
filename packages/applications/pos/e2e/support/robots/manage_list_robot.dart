// A list opened from จัดการ (ประเภทสินค้า, ร้านขายสินค้า): its rows, its add
// button, and the add and edit forms it pushes.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import '../pump.dart';
import 'form_driver.dart';
import 'scroll.dart';
import 'shell_robot.dart';

class ManageListRobot {
  ManageListRobot(this.shell, {required this.card, required this.addLabel});

  final ShellRobot shell;

  /// The จัดการ card that opens the list, which is also its title.
  final String card;

  /// The add button's tooltip.
  final String addLabel;

  late final form = FormDriver(shell);

  WidgetTester get tester => shell.tester;

  Finder get _title => shell.appBarTitle(card);

  /// The row titled [name].
  Finder row(String name) => find.widgetWithText(ListTile, name);

  Future<void> open() async {
    await shell.openManage();
    await shell.openManageTile(card);
    await pumpUntilFound(tester, _title);
    await shell.expectScreenWithoutError(_title);
  }

  /// Leaves the list for จัดการ and opens it again, so it is read afresh.
  Future<void> reopen() async {
    await shell.pageBack();
    await open();
  }

  /// Whether the list shows a row titled [name], scrolling to it.
  Future<bool> lists(String name) async {
    await pumpUntil(
        tester,
        () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
        'the $card list to load');
    final list = find.byType(Scrollable);
    if (list.evaluate().isEmpty) return false;
    return scrollUntilShown(tester, list.first, row(name),
        what: '"$name" in $card');
  }

  /// Opens the add form, fills it through [fill], saves it, and returns to
  /// the list (the form stays open for the next one, so it is left).
  Future<void> add(Future<void> Function(FormDriver form) fill,
      {required String name}) async {
    await tester.tap(find.byTooltip(addLabel).hitTestable());
    await tester.pumpAndSettle();
    await fill(form);
    await shell.tapTitleBarAction('ยืนยัน');
    await shell.expectSnackbar('เพิ่ม $name สำเร็จ');
    await shell.waitForSnackbarToClose();
    await _closeForm();
  }

  /// Leaves an add or edit form by its title bar's ปิด, back to the list.
  Future<void> _closeForm() async {
    await shell.closeDialog();
    await tester.pumpAndSettle();
    await pumpUntilFound(tester, _title);
  }

  /// Opens the row [name]'s edit form.
  Future<void> openRow(String name) async {
    final target = row(name).hitTestable();
    await tester.tap(target.first);
    await tester.pumpAndSettle();
  }

  /// Saves the open edit form (which stays open), waits out its snackbar,
  /// and leaves it for the list.
  Future<void> save({required String name}) async {
    await shell.tapTitleBarAction('ยืนยัน');
    await shell.expectSnackbar('บันทึก $name สำเร็จ');
    await shell.waitForSnackbarToClose();
    await _closeForm();
  }

  /// Deletes from the open edit form with [deleteLabel], confirmed; the form
  /// closes back to the list.
  Future<void> delete(String deleteLabel) async {
    final button = find.text(deleteLabel);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button.hitTestable());
    await tester.pump();
    await shell.confirm();
    await pumpUntilFound(tester, _title);
    await shell.expectScreenWithoutError(_title);
  }
}

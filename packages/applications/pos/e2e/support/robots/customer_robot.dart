// The customer pages under "จัดการ" on a wide screen: the list on the left,
// and on the right the menu, the add form, a customer's detail or its edit
// form.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/widgets/loading_dialog.dart';
import 'package:design_system/widgets/title_bar.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/customer/main/customer_orders_widget.dart';
import 'package:pos/presentation/customer/main/customers_widget.dart';
import '../pump.dart';
import 'scroll.dart';
import 'shell_robot.dart';

const _manageTile = 'จัดการลูกค้า';
const _listTitle = 'ข้อมูลลูกค้า';
const _addMenuItem = 'เพิ่มลูกค้า';
const _nameField = 'ชื่อลูกค้า';
const _phoneField = 'โทรศัพท์';
const _addressField = 'ที่อยู่';
const _typeField = 'ประเภทลูกค้า';
const _deleteButton = 'ลบลูกค้า';
const _deleteQuestion = 'ต้องการลบลูกค้าใช่หรือไม่?';
const _historyTab = 'ประวัติการซื้อ';

/// A save's outcome (the next panel, or an error alert) arrives over HTTP.
const _saveTimeout = Duration(seconds: 30);

/// One drag of the list; about four rows.

final _list = find.byType(CustomersWidget);

/// The add beside the list: the wide pane's button (with nothing chosen), or
/// a menu entry.
final _menu = find
    .ancestor(of: find.text(_addMenuItem), matching: _addControl)
    .hitTestable();
final _addControl =
    find.byWidgetPredicate((w) => w is ListTile || w is ButtonStyleButton);

/// The error alert. The saving spinner is an AlertDialog too, so the alert
/// is told apart by its title.
final _alert = find.ancestor(
    of: find.text('พบข้อผิดพลาด'), matching: find.byType(AlertDialog));
final _saving = find.byType(LoadingDialog);

class CustomerRobot {
  CustomerRobot(this.shell);

  final ShellRobot shell;

  WidgetTester get tester => shell.tester;

  // --- The list -------------------------------------------------------------

  /// From anywhere in the shell: จัดการ → จัดการลูกค้า, until the list has
  /// loaded without an error.
  Future<void> openList() async {
    await shell.openManage();
    await shell.openManageTile(_manageTile);
    await _awaitListLoaded();
  }

  /// Leaves the customer page for จัดการ and comes back, which is what
  /// reloads the list on a wide screen.
  Future<void> reenterList() async {
    await shell.backFromCustomers();
    await pumpUntilFound(tester, find.text(_manageTile).hitTestable());
    await shell.openManageTile(_manageTile);
    await _awaitListLoaded();
  }

  Future<void> _awaitListLoaded() async {
    await shell.expectScreenWithoutError(find.text(_listTitle));
    await pumpUntilGone(tester,
        find.descendant(of: _list, matching: find.byType(ProgressIndicator)));
    expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsNothing,
        reason: 'the customer list failed to load');
  }

  /// The list row titled [name] and, if given, subtitled [code]. Removed
  /// customers stay listed under the same name, so [code] (unique per
  /// customer) picks the one meant.
  Finder _listRow(String name, String? code) => find.descendant(
      of: _list,
      matching: find.byWidgetPredicate((w) =>
          w is ListTile &&
          _textOf(w.title) == name &&
          (code == null || _textOf(w.subtitle) == code)));

  static String? _textOf(Widget? widget) => widget is Text ? widget.data : null;

  /// Scrolls the list from its top to its end looking for [name] (and
  /// [code]); true once its row is on screen. The list may hold real
  /// customers, in any order, so the E2E one is found by its exact name.
  Future<bool> scrollListTo(String name, {String? code}) => scrollUntilShown(
        tester,
        // The list's own Scrollable: the search field above it has one too.
        find.descendant(
            of: find.descendant(of: _list, matching: find.byType(ListView)),
            matching: find.byType(Scrollable)),
        _listRow(name, code),
        what: 'the customer $name ${code ?? ''}',
      );

  /// Opens the detail of [name] (with [code]) from the list.
  Future<void> open(String name, {String? code}) async {
    expect(await scrollListTo(name, code: code), isTrue,
        reason: '$name $code is not listed');
    await tester.tap(_listRow(name, code).hitTestable());
    await tester.pump();
    await _awaitOutcome(detailRow(_nameField, name));
  }

  // --- Add ------------------------------------------------------------------

  Finder get addFormTitle => find
      .descendant(of: _topTitleBar, matching: find.text(_addMenuItem))
      .hitTestable();

  Future<void> openAddForm() async {
    await tester.tap(_menu);
    await tester.pump();
    await pumpUntilFound(tester, addFormTitle);
  }

  /// Adds a customer, of [type] if given (else the form's default,
  /// 'ลูกค้าทั่วไป'); returns once the menu is back.
  Future<void> add(
    String name, {
    required String phone,
    String? type,
    String? address,
  }) async {
    await openAddForm();
    if (type != null) await _chooseType(type);
    await _enter(_nameField, name);
    if (address != null) await _enter(_addressField, address);
    await _enter(_phoneField, phone);
    await submitForm();
    await _awaitOutcome(_menu);
  }

  /// Presses 'ยืนยัน' on the add or edit form.
  Future<void> submitForm() async {
    await shell.tapTitleBarAction('ยืนยัน');
    await tester.pump();
  }

  // --- Detail, edit, delete -------------------------------------------------

  /// The detail row [label] showing [value].
  Finder detailRow(String label, String value) => find
      .descendant(
          of: find.widgetWithText(ListTile, label), matching: find.text(value))
      .hitTestable();

  /// From the detail: 'แก้ไข', change what is given, 'ยืนยัน'; returns once
  /// the detail shows the saved phone.
  Future<void> edit({String? name, String? phone}) async {
    await shell.tapTitleBarAction('แก้ไข');
    await pumpUntilFound(tester, _field(_nameField));
    if (name != null) await _enter(_nameField, name);
    if (phone != null) await _enter(_phoneField, phone);
    await submitForm();
    await _awaitOutcome(phone == null
        ? find.text('หมายเลขลูกค้า')
        : detailRow(_phoneField, phone));
  }

  /// From the detail: 'แก้ไข', 'ลบลูกค้า', confirm; returns once the menu is
  /// back.
  Future<void> delete() async {
    await shell.tapTitleBarAction('แก้ไข');
    final button = find.widgetWithText(TextButton, _deleteButton);
    await pumpUntilFound(tester, button);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button.hitTestable());
    await tester.pump();
    await pumpUntilFound(tester, find.text(_deleteQuestion).hitTestable());
    await shell.confirm();
    await _awaitOutcome(_menu);
  }

  // --- Purchase history -----------------------------------------------------

  /// From the detail: the ประวัติการซื้อ tab, until its bills have loaded
  /// without an error.
  Future<void> openPurchaseHistory() async {
    await tester.tap(find
        .descendant(of: find.byType(TabBar), matching: find.text(_historyTab))
        .hitTestable());
    await tester.pump();
    // The tab's page slides in; its rows take taps once it has settled.
    await pumpUntil(tester, () => !_tabMoving(), 'the $_historyTab tab to settle');
    await pumpUntilFound(tester, find.byType(CustomerOrdersWidget));
    await pumpUntilGone(
        tester,
        find.descendant(
            of: find.byType(CustomerOrdersWidget),
            matching: find.byType(ProgressIndicator)),
        timeout: _saveTimeout);
    expect(find.text('ลองใหม่'), findsNothing,
        reason: 'the purchase history failed to load');
  }

  bool _tabMoving() {
    final bar = find.byType(TabBar).evaluate().firstOrNull;
    final controller = (bar?.widget as TabBar?)?.controller;
    if (controller == null) return false;
    return controller.indexIsChanging ||
        (controller.animation?.isAnimating ?? false);
  }

  /// The purchase-history row of the bill [code].
  Finder historyRow(String code) => find
      .descendant(
          of: find.byType(CustomerOrdersWidget), matching: find.text(code))
      .hitTestable();

  // --- Form fields ----------------------------------------------------------

  Finder _field(String label) => find
      .byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label)
      .hitTestable();

  /// Opens the customer-type dropdown and picks [type].
  Future<void> _chooseType(String type) async {
    await tester.tap(find
        .byWidgetPredicate(
            (w) => w is InputDecorator && w.decoration.labelText == _typeField)
        .hitTestable());
    await tester.pump();
    final option = find.text(type).hitTestable();
    await pumpUntilFound(tester, option);
    await tester.tap(option.last);
    await tester.pump();
    // Once the menu has closed only the field shows the choice.
    await pumpUntil(tester, () => find.text(type).evaluate().length == 1,
        'the type menu to close on $type');
  }

  /// The field [label] showing the validation message [error].
  Finder fieldError(String label, String error) => find
      .byWidgetPredicate((w) =>
          w is TextField &&
          w.decoration?.labelText == label &&
          w.decoration?.errorText == error)
      .hitTestable();

  Future<void> _enter(String label, String text) async {
    await tester.enterText(_field(label), text);
    await tester.pump();
  }

  Finder get _topTitleBar => find.byType(TitleBar).hitTestable().last;

  /// Waits for [arrived] or an error alert; fails with the alert's text, or
  /// watches [arrived] for late errors.
  Future<void> _awaitOutcome(Finder arrived) async {
    await pumpUntil(
      tester,
      () => arrived.evaluate().isNotEmpty || _alert.evaluate().isNotEmpty,
      '${arrived.describeMatch(Plurality.one)} or an error alert',
      timeout: _saveTimeout,
    );
    if (_alert.evaluate().isNotEmpty) {
      fail('Alert dialog: ${_texts(_alert).join(' | ')}');
    }
    await pumpUntilGone(tester, _saving);
    await shell.expectScreenWithoutError(arrived);
  }

  List<String> _texts(Finder within) => find
      .descendant(of: within, matching: find.byType(Text))
      .evaluate()
      .map((e) => (e.widget as Text).data ?? '')
      .toList();
}

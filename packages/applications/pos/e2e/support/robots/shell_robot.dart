// The parts of the app every screen shares: the tabs, the "จัดการ" tiles,
// snackbars, the confirm and error dialogs, and TitleBar dialogs.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/app_card.dart';
import 'package:design_system/widgets/app_shell_tabs.dart';
import 'package:design_system/widgets/filter_pills.dart';
import 'package:design_system/widgets/title_bar.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/core/page_bar.dart';
import '../env.dart';
import '../pump.dart';
import 'package:pos/presentation/order/bill_summary.dart';

/// Long enough for a screen's first load to answer and, if it fails, for the
/// error snackbar or alert to show: the local server answers in well under
/// 2 s; the hosted API, over the internet, gets 6 s. A slower answer can
/// still show an error after the watch has ended.
final _errorWatch = Duration(seconds: E2EEnv.isHosted ? 6 : 2);

/// The role is read from the stored session after the shell first draws
/// (a keep-alive call on the hosted target).
final _roleWatch = Duration(seconds: E2EEnv.isHosted ? 3 : 1);
const _step = Duration(milliseconds: 100);

final _snackbar = find.byKey(const Key('snackbar'));

/// CustomSnackBar.showErrorSnackBar: red, text "ข้อผิดพลาด: …".
final _errorRed = Colors.red[400];
final _errorAlertTitle = find.text('พบข้อผิดพลาด').hitTestable();
final _confirmTitle = find.text('แจ้งเตือน').hitTestable();

class ShellRobot {
  ShellRobot(this.tester);

  final WidgetTester tester;

  // --- Tabs and the account menu -------------------------------------------

  /// The shell's tab [label], found by the widget that draws it (a phone's
  /// bottom bar shows a shorter name).
  Finder tab(String label) => find
      .byWidgetPredicate((w) => w is AppShellTab && w.label == label)
      .hitTestable();

  /// Opens the account menu and presses its entry [label].
  Future<void> chooseFromAccountMenu(String label) async {
    await tester
        .tap(find.byTooltip(AppShellAccountButton.tooltip).hitTestable());
    await tester.pump();
    final entry = find.text(label).hitTestable();
    await pumpUntilFound(tester, entry);
    await tester.tap(entry);
    await tester.pump();
  }

  Future<void> openSelling() =>
      _openFromTab('ขายสินค้า', find.text('ตะกร้าสินค้า #1'));

  Future<void> openOrders() =>
      _openFromTab('รายการขาย', find.byType(BillSummary));

  Future<void> openProducts() =>
      _openFromTab('สินค้า', searchField('ค้นหาสิ่งที่คุณต้องการ...'));

  Future<void> openManage() =>
      _openFromTab('จัดการ', find.text('ร้านค้าของฉัน'));

  Future<void> openUserInfo() async {
    await chooseFromAccountMenu('ข้อมูลผู้ใช้งาน');
    await pumpUntilFound(tester, find.text('ข้อมูลของฉัน').hitTestable());
  }

  Future<void> _openFromTab(String label, Finder arrived) async {
    await tester.tap(tab(label));
    await tester.pump();
    await pumpUntilFound(tester, arrived.hitTestable());
  }

  /// Taps a "จัดการ" tile; the caller waits for the screen it opens.
  Future<void> openManageTile(String label) async {
    await tester.tap(find.widgetWithText(AppCard, label).hitTestable());
    await tester.pump();
  }

  // --- Leaving a screen -----------------------------------------------------

  /// A pushed page's back arrow: the app's own (named ย้อนกลับ) or, on the
  /// user pages, Material's. The shell itself has none.
  static final backArrow =
      find.byWidgetPredicate((w) => w is PageBackButton || w is BackButton);

  /// The back arrow of a pushed page; returns once the page has finished
  /// animating out.
  Future<void> pageBack() async {
    await tester.tap(backArrow.hitTestable());
    await tester.pump();
    await pumpUntilGone(tester, backArrow);
  }

  /// The customer list is pushed over จัดการ; its arrow returns there.
  Future<void> backFromCustomers() async {
    await tester.tap(find.byTooltip('ย้อนกลับ').hitTestable().last);
    await tester.pump();
  }

  // --- Screen content -------------------------------------------------------

  Finder appBarTitle(String title) => find
      .descendant(of: find.byType(AppBar), matching: find.text(title))
      .hitTestable();

  /// A search box by its hint. The hint text itself is never hit-testable
  /// (the decorator hit-tests only the input), so match the field.
  Finder searchField(String hint) => find
      .byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == hint)
      .hitTestable();

  /// The bills list's channel pill [label] (ทั้งหมด, หน้าร้าน, ออนไลน์).
  Finder filterPill(String label) => find
      .descendant(
          of: find.byType(FilterPills<String>),
          matching: find.ancestor(
              of: find.text(label), matching: find.byType(InkWell)))
      .hitTestable();

  Finder get rangeDropdown =>
      find.byWidgetPredicate((w) => w is DropdownButton).hitTestable();

  /// Waits for [screen], then watches it for [_errorWatch] and fails on the
  /// first error snackbar or alert dialog.
  Future<void> expectScreenWithoutError(Finder screen) async {
    await pumpUntilFound(tester, screen.hitTestable());
    await _watchForErrors();
  }

  /// Gives the signed-in role time to reach the shell, so that an absence
  /// asserted next is not merely "not drawn yet".
  Future<void> waitForRoleToApply() async {
    final clock = Stopwatch()..start();
    while (clock.elapsed < _roleWatch) {
      await tester.pump(_step);
    }
  }

  Future<void> _watchForErrors() async {
    final clock = Stopwatch()..start();
    while (true) {
      _checkErrors();
      if (clock.elapsed >= _errorWatch) return;
      await tester.pump(_step);
    }
  }

  /// Fails on any alert dialog or error snackbar.
  void _checkErrors() {
    final alerts = find.byType(AlertDialog);
    if (alerts.evaluate().isNotEmpty) {
      fail('Alert dialog: ${_texts(alerts).join(' | ')}');
    }
    final errors = [
      for (final element in find.byType(SnackBar).evaluate())
        if (_errorText(element) case final text?) text,
    ];
    if (errors.isNotEmpty) fail('Error snackbar: ${errors.first}');
  }

  /// The text of an error snackbar (red, or saying "Error:"), else null.
  String? _errorText(Element element) {
    final snackbar = element.widget as SnackBar;
    final text = _texts(find.byElementPredicate((e) => e == element)).join(' ');
    final isError =
        snackbar.backgroundColor == _errorRed || text.contains('Error:');
    return isError ? text : null;
  }

  // --- Snackbars and dialogs ------------------------------------------------

  Future<void> expectSnackbar(String text) => pumpUntilFound(tester,
      find.descendant(of: _snackbar, matching: find.text(text)).hitTestable());

  /// Snackbars outlive the screen that showed them; wait them out before
  /// judging the next screen.
  Future<void> waitForSnackbarToClose() => pumpUntilGone(tester, _snackbar);

  /// Presses 'ยืนยัน' in the 'แจ้งเตือน' confirm dialog.
  Future<void> confirm() => _pressInDialog(_confirmTitle, 'ยืนยัน');

  /// Presses 'ยกเลิก' in the 'แจ้งเตือน' confirm dialog.
  Future<void> cancelConfirm() => _pressInDialog(_confirmTitle, 'ยกเลิก');

  /// Presses 'ตกลง' in the 'พบข้อผิดพลาด' alert.
  Future<void> dismissAlert() => _pressInDialog(_errorAlertTitle, 'ตกลง');

  Future<void> _pressInDialog(Finder title, String button) async {
    await pumpUntilFound(tester, title);
    final dialog = find.ancestor(of: title, matching: find.byType(AlertDialog));
    await tester.tap(find
        .descendant(
            of: dialog, matching: find.widgetWithText(TextButton, button))
        .hitTestable());
    await tester.pump();
    await pumpUntilGone(tester, title);
  }

  /// Presses the right-hand action [label] of the TitleBar on top.
  Future<void> tapTitleBarAction(String label) => _tapInTopTitleBar(label);

  /// Presses 'ปิด' on the TitleBar on top.
  Future<void> closeDialog() => _tapInTopTitleBar('ปิด');

  Future<void> _tapInTopTitleBar(String label) async {
    final top = find.byType(TitleBar).hitTestable().last;
    await tester.tap(find.descendant(
        of: top, matching: find.widgetWithText(TextButton, label)));
    await tester.pump();
  }

  /// Every text under [within], plain or rich.
  List<String> _texts(Finder within) => find
      .descendant(of: within, matching: find.byType(RichText))
      .evaluate()
      .map((e) => (e.widget as RichText).text.toPlainText())
      .toList();
}

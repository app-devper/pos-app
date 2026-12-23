// The goods receipts under "จัดการ": the receipt list (embedded in the
// shell), the receipt page pushed over it, its add-item dialog, and the add
// supplier page pushed from it.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/widgets/loading_dialog.dart';
import 'package:design_system/widgets/title_bar.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/presentation/receive/main/receives_widget.dart';
import 'package:pos/presentation/receive/manage/receive_item_dialog.dart';
import '../pump.dart';
import 'form_driver.dart';
import 'product_picker.dart';
import 'shell_robot.dart';
import 'package:pos/presentation/receive/manage/receive_line_tile.dart';

const _manageTile = 'ใบรับสินค้า';
const _searchHint = 'ค้นหาเลขที่ใบรับสินค้า...';
const _supplierField = 'ร้านขายสินค้า';

/// The add-supplier form needs a name and an address; pos-api takes any
/// address.
const _supplierAddress = 'E2E';

final _list = find.byType(ReceivesWidget);

/// The add: the wide pane's button (with nothing chosen), or the narrow
/// layout's menu entry.
final _addMenu = find.ancestor(
    of: find.text('เพิ่มใบรับสินค้า'),
    matching:
        find.byWidgetPredicate((w) => w is ListTile || w is ButtonStyleButton));
final _createButton = find.byKey(const Key('add'));
final _addItemButton = find.byKey(const Key('product'));
final _importButton = find.byKey(const Key('import-receive'));
final _importedMarker = find.byKey(const Key('receive-imported'));
final _itemDialog = find.byType(ReceiveItemDialog);
final _deleteButton = find.byKey(const Key('delete-receive'));
final _saving = find.byType(LoadingDialog);

/// One line of a receipt.
class ReceiptItem {
  const ReceiptItem({
    required this.productName,
    required this.quantity,
    required this.cost,
    required this.lot,
    required this.expiry,
  });

  final String productName;
  final int quantity;
  final double cost;
  final String lot;

  /// YYYY-MM-DD; the dialog takes it as DD/MM/YYYY, so it is converted when
  /// typed.
  final String expiry;
}

class ReceiveRobot {
  ReceiveRobot(this.shell) : form = FormDriver(shell);

  final ShellRobot shell;
  final FormDriver form;

  WidgetTester get tester => shell.tester;

  // --- The list -------------------------------------------------------------

  /// From anywhere in the shell: จัดการ → the goods-receipt tile, until the
  /// list has loaded without an error.
  Future<void> openList() async {
    await shell.openManage();
    await shell.openManageTile(_manageTile);
    await _awaitListLoaded();
  }

  Future<void> _awaitListLoaded() async {
    await shell.expectScreenWithoutError(shell.searchField(_searchHint));
    await pumpUntilGone(tester,
        find.descendant(of: _list, matching: find.byType(ProgressIndicator)));
    expect(find.text('ลองใหม่'), findsNothing,
        reason: 'the receipt list failed to load');
  }

  Finder _row(String code) => find
      .descendant(
          of: _list,
          matching: find.byWidgetPredicate((w) =>
              w is ListTile &&
              w.title is Text &&
              (w.title as Text).data == code))
      .hitTestable();

  /// Whether the list shows the receipt [code] once searched for.
  Future<bool> isListed(String code) async {
    await tester.enterText(shell.searchField(_searchHint), code);
    await tester.pump();
    return _row(code).evaluate().isNotEmpty;
  }

  /// Opens the receipt [code] from the list.
  Future<void> openListed(String code) async {
    expect(await isListed(code), isTrue, reason: 'receipt $code not listed');
    await tester.tap(_row(code));
    await tester.pump();
    await form.awaitOutcome(shell.appBarTitle('รับสินค้า'));
  }

  /// The receipt page's back arrow; the list reloads behind it.
  Future<void> leave() async {
    await _back(shell.appBarTitle('รับสินค้า'));
    await _awaitListLoaded();
  }

  // --- A new receipt --------------------------------------------------------

  /// 'เพิ่มใบรับสินค้า', picks [supplierName] (adding it first through the
  /// add-supplier page if the picker lacks it), types [reference] and
  /// creates the receipt; returns once it can take items.
  Future<void> create({
    required String supplierName,
    required String reference,
  }) async {
    await tester.tap(_addMenu.hitTestable());
    await tester.pump();
    await form.awaitOutcome(_createButton);
    if (!_supplierOptions().contains(supplierName)) {
      await _addSupplier(supplierName);
    }
    await form.choose(_supplierField, supplierName);
    await form.enter('หมายเลขอ้างอิง', reference);
    await tester.tap(_createButton.hitTestable());
    await tester.pump();
    await form.awaitOutcome(_addItemButton);
    await shell.expectSnackbar('เพิ่มสำเร็จ');
  }

  /// The supplier names the picker offers.
  List<String> _supplierOptions() {
    final picker = find.byType(DropdownButton<Supplier>);
    if (picker.evaluate().isEmpty) return const [];
    final items = tester.widget<DropdownButton<Supplier>>(picker).items ?? [];
    return [
      for (final item in items)
        if (item.value case final s?) s.name
    ];
  }

  /// The picker's add button, the add-supplier form (a TitleBar page: ยืนยัน
  /// at the right, ปิด at the left), and back; the receipt page reloads its
  /// suppliers on return.
  Future<void> _addSupplier(String name) async {
    await tester.tap(find.byKey(const Key('supplier')).hitTestable());
    await tester.pump();
    final page = find
        .descendant(
            of: find.byType(TitleBar), matching: find.text('เพิ่มร้านค้า'))
        .hitTestable();
    await pumpUntilFound(tester, page);
    await form.enter('ชื่อผู้ขาย*', name);
    await form.enter('ที่อยู่*', _supplierAddress);
    await shell.tapTitleBarAction('ยืนยัน');
    await shell.expectSnackbar('เพิ่ม $name สำเร็จ');
    await shell.closeDialog();
    await pumpUntilGone(tester, page);
    await pumpUntil(tester, () => _supplierOptions().contains(name),
        'the supplier picker to offer $name');
  }

  /// Taps the top page's back arrow and waits for [page] to leave (the page
  /// under it has a back arrow too).
  Future<void> _back(Finder page) async {
    await tester.tap(ShellRobot.backArrow.hitTestable().last);
    await tester.pump();
    await pumpUntilGone(tester, page);
  }

  // --- Items, import, delete ------------------------------------------------

  /// 'เพิ่มรายการสินค้า', fills the dialog and adds the line; returns once
  /// the saved line is listed.
  Future<void> addItem(ReceiptItem item) async {
    await tester.tap(_addItemButton.hitTestable());
    await tester.pump();
    await pumpUntilFound(tester, _itemDialog.hitTestable());
    // The product is chosen through the product picker and its search.
    await tester.tap(form.field('สินค้า', within: _itemDialog));
    await tester.pump();
    await pickProductByName(shell, item.productName);
    await pumpUntilGone(tester, productPicker);
    await form.enter('จำนวน (', '${item.quantity}',
        within: _itemDialog, prefix: true);
    await form.enter('ต้นทุนต่อหน่วย', _money(item.cost), within: _itemDialog);
    await form.enter('เลขล็อต', item.lot, within: _itemDialog);
    await form.enter('วันหมดอายุ', _typedDate(item.expiry),
        within: _itemDialog);
    await tester.tap(find
        .descendant(
            of: _itemDialog,
            matching: find.widgetWithText(TextButton, 'ยืนยัน'))
        .hitTestable());
    await tester.pump();
    // The line can show while the dialog is still fading out.
    await form.awaitClosed(_itemDialog);
    await form.awaitOutcome(itemRow(item));
  }

  /// The receipt line for [item]: its product, quantity and unit cost (shown
  /// as `Name: <product>` and `Quantity: <n> Cost: <cost>`).
  Finder itemRow(ReceiptItem item) => _line(item).hitTestable();

  /// Whether [item]'s line is on the page, on screen or scrolled out of
  /// view.
  bool isOnPage(ReceiptItem item) => _line(item).evaluate().isNotEmpty;

  /// [item]'s line, on screen or scrolled out of view.
  Finder _line(ReceiptItem item) => find.byWidgetPredicate((w) =>
      w is ReceiveLineTile &&
      w.line.product?.name == item.productName &&
      w.line.quantity == item.quantity &&
      _money(w.line.costPrice) == _money(item.cost));

  /// The bin on [item]'s line and its confirm; returns once the save is
  /// done and the line is no longer on the page, even below the fold.
  Future<void> deleteItem(ReceiptItem item) async {
    final bin = find.descendant(
        of: _line(item), matching: find.byIcon(Icons.delete));
    await shell.waitForSnackbarToClose();
    await tester.ensureVisible(bin);
    await tester.pump();
    await tester.tap(bin.hitTestable());
    await tester.pump();
    await shell.confirm();
    await pumpUntilGone(tester, _line(item),
        timeout: const Duration(seconds: 30));
    await pumpUntilGone(tester, _saving);
    await shell.expectScreenWithoutError(_addItemButton);
  }

  /// 'นำเข้าสต็อก' and its confirm; returns once the page says it imported.
  Future<void> import() async {
    // The 'บันทึกสำเร็จ' bar from adding the line covers this button
    // until it closes by itself.
    await shell.waitForSnackbarToClose();
    await pumpUntilFound(tester, _importButton);
    // The page scrolls: on a small screen the button is below the fold.
    await tester.ensureVisible(_importButton);
    await tester.pump();
    await tester.tap(_importButton.hitTestable());
    await tester.pump();
    await shell.confirm();
    await form.awaitOutcome(_importedMarker);
  }

  /// The receipt page shows it was imported: the marker, locked lines, and
  /// no import button.
  Future<void> expectImported() async {
    await pumpUntilFound(tester, _importedMarker.hitTestable());
    await pumpUntilFound(tester, find.byIcon(Icons.lock).hitTestable());
    expect(_importButton, findsNothing);
  }

  /// The red 'ลบใบรับสินค้า' at the end of the page (the lines have delete
  /// icons too; the button is there only for a draft) and its confirm;
  /// returns once the list is back.
  Future<void> deleteDraft() async {
    await pumpUntilFound(tester, _deleteButton);
    await tester.ensureVisible(_deleteButton);
    await tester.pump();
    await tester.tap(_deleteButton.hitTestable());
    await tester.pump();
    await shell.confirm();
    await pumpUntilGone(tester, shell.appBarTitle('รับสินค้า'));
    await _awaitListLoaded();
  }

  /// A YYYY-MM-DD date as the dialog's date field takes it: DD/MM/YYYY.
  static String _typedDate(String yyyyMmDd) {
    final parts = yyyyMmDd.split('-');
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  /// A cost as the dialog and the line show it: two decimals.
  static String _money(double value) => value.toStringAsFixed(2);
}

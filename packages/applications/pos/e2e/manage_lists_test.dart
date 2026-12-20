// The categories and suppliers lists under "จัดการ": a record is added,
// listed, changed and deleted through their screens, against a real
// pos-api. Until 2026-12-20 nothing in the app opened these lists. Run with
// tools/e2e/run.sh local manage_lists_test.dart.
//
// Local target only: the hosted shop's categories and suppliers are its
// own, and these tests add and delete records.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'support/api/manage_list_api.dart';
import 'support/app.dart';
import 'support/cleanup.dart';
import 'support/customer_plan.dart';
import 'support/env.dart';
import 'support/robots/manage_list_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/run_data.dart';

void main() {
  initE2E();

  testWidgets('a category is added, listed, renamed and deleted',
      (tester) async {
    // Arrange
    final categories = await _openList(tester,
        card: 'ประเภทสินค้า', addLabel: 'เพิ่มหมวดหมู่');
    final name = RunData.name('category');
    final renamed = '$name renamed';
    final code = 'E2E${E2EEnv.runId}';
    Cleanup.add(name, () async {
      await removeCategoriesNamed(name);
      await removeCategoriesNamed(renamed);
    });

    // Act
    await categories.add(name: name, (form) async {
      await form.enter('ชื่อประเภท*', name);
      await form.enter('รหัส*', code);
      await tester.tap(find.text('ต้องระบุลูกค้าเมื่อขาย'));
      await tester.pump();
    });

    // Assert: listed, and stored as entered
    expect(await categories.lists(name), isTrue);
    final stored = (await categoriesNamed(name)).single;
    expect(stored.value, code);
    expect(stored.requireCustomerOrder, isTrue);

    // Act
    await categories.openRow(name);
    await categories.form.enter('ชื่อประเภท*', renamed);
    await categories.save(name: renamed);
    await categories.reopen();

    // Assert: the edit kept the setting it did not touch
    expect(await categories.lists(renamed), isTrue);
    final edited = (await categoriesNamed(renamed)).single;
    expect(edited.requireCustomerOrder, isTrue,
        reason: 'renaming keeps ต้องระบุลูกค้าเมื่อขาย');

    // Act
    await categories.openRow(renamed);
    await categories.delete('ลบหมวดหมู่');

    // Assert
    expect(await categories.lists(renamed), isFalse);
    expect(await categoriesNamed(renamed), isEmpty);
  }, skip: E2EEnv.isHosted, timeout: e2eTestTimeout);

  testWidgets('a supplier is added, listed, changed and deleted',
      (tester) async {
    // Arrange
    final suppliers = await _openList(tester,
        card: 'ร้านขายสินค้า', addLabel: 'เพิ่มร้านขายสินค้า');
    final name = RunData.name('supplier listed');
    Cleanup.add(name, () => removeSuppliersNamed(name));
    final phone = runPhone(E2EEnv.runId);

    // Act
    await suppliers.add(name: name, (form) async {
      await form.enter('ชื่อผู้ขาย*', name);
      await form.enter('ที่อยู่*', 'E2E address');
    });

    // Assert
    expect(await suppliers.lists(name), isTrue);

    // Act
    await suppliers.openRow(name);
    await suppliers.form.enter('เบอร์โทร', phone);
    await suppliers.save(name: name);
    await suppliers.reopen();

    // Assert: the row shows the new phone, and the server has it
    expect(await suppliers.lists(name), isTrue);
    expect(
        find.descendant(
            of: suppliers.row(name), matching: find.text(phone)),
        findsOneWidget);
    final stored = (await suppliersNamed(name)).single;
    expect(stored.phone, phone);
    expect(stored.address, 'E2E address');

    // Act
    await suppliers.openRow(name);
    await suppliers.delete('ลบร้านขายสินค้า');

    // Assert: pos-api keeps a deleted supplier, marked INACTIVE; the app
    // leaves it out of the list (and of a receipt's picker, pinned by
    // receive_manage_view_model_test.dart).
    expect(await suppliers.lists(name), isFalse);
    expect((await suppliersNamed(name)).single.isDeleted, isTrue);
  }, skip: E2EEnv.isHosted, timeout: e2eTestTimeout);
}

Future<ManageListRobot> _openList(WidgetTester tester,
    {required String card, required String addLabel}) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  final list =
      ManageListRobot(ShellRobot(tester), card: card, addLabel: addLabel);
  await list.open();
  return list;
}

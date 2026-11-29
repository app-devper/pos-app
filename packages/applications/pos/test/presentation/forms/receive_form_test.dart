// The goods receipt page on the form kit: the supplier is required at its
// field, the delete shows only for a draft, the import asks first, and the
// page keeps to 640 px and the keyboard.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/receive/param.dart';
import 'package:pos/domain/model/receive/receive.dart';
import 'package:pos/domain/model/receive/receive_item.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/repositories/receive_repository.dart';
import 'package:pos/domain/repositories/supplier_repository.dart';
import 'package:pos/presentation/receive/manage/receive_manage_page.dart';
import 'package:pos/presentation/receive/manage/receive_manage_view_model.dart';
import '../../support/form_harness.dart';
import '../receive/manage/receive_manage_view_model_test.dart' as receipts;

class RecordingReceives extends receipts.FakeReceiveRepository {
  RecordingReceives({super.receive, super.items});

  final created = <ReceiveParam>[];
  var imported = 0;

  @override
  Future<Receive> createReceive(ReceiveParam param) {
    created.add(param);
    return super.createReceive(param);
  }

  @override
  Future<Receive> importReceiveById(String receiveId) {
    imported++;
    return super.importReceiveById(receiveId);
  }
}

late RecordingReceives _repo;

final _supplier =
    Supplier(id: 's1', name: 'ACME', address: '', phone: '', taxId: '');

Future<void> _pump(
  WidgetTester tester, {
  Receive? receive,
  List<ReceiveItem> items = const [],
  double textScale = 1,
}) async {
  await sl.reset();
  _repo = RecordingReceives(receive: receive, items: items);
  final SupplierRepository suppliers =
      receipts.FakeSupplierRepository(suppliers: [_supplier]);
  final ReceiveRepository receives = _repo;
  sl.registerFactory(() => ReceiveManageViewModel(
        receiveRepo: receives,
        supplierRepo: suppliers,
        productRepo: receipts.FakeProductRepository(),
      ));
  await tester.pumpWidget(formPageApp(
      ReceiveManagePage(key: UniqueKey(), receiveId: receive?.id),
      textScale: textScale));
  await settleForm(tester);
}

Receive _draft() => receipts.buildReceive('r1');

Receive _imported() => Receive(
    id: 'r1',
    supplierId: 's1',
    code: 'RC-r1',
    reference: 'ref',
    totalCost: 0,
    createdDate: '',
    status: 'IMPORTED');

/// The confirm dialog's cancel (first) and confirm (last) buttons.
final _confirmButtons = find.descendant(
    of: find.byType(AlertDialog), matching: find.byType(TextButton));

final _deleteButton = find.byKey(const Key('delete-receive'));

void main() {
  tearDown(() async => sl.reset());

  testWidgets('creating without a supplier is refused at the supplier field',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);

    // Act
    await tester.tap(find.byKey(const Key('add')));
    await settleForm(tester);

    // Assert
    expect(find.text('กรุณาเลือกร้านขายสินค้า'), findsOneWidget);
    expect(_repo.created, isEmpty);
  });

  testWidgets('creating with a supplier sends it and the trimmed reference',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);
    await tester.tap(find.byType(DropdownButtonFormField<Supplier>));
    await settleForm(tester);
    await tester.tap(find.text('ACME').last);
    await settleForm(tester);
    await enterField(tester, 'หมายเลขอ้างอิง', '  R-1 ');

    // Act
    await tester.tap(find.byKey(const Key('add')));
    await settleForm(tester);

    // Assert
    expect(_repo.created.single.supplierId, 's1');
    expect(_repo.created.single.reference, 'R-1');
  });

  testWidgets('the reference label is spelled correctly', (tester) async {
    // Arrange / Act
    useViewport(tester, const Size(800, 1200));
    await _pump(tester);

    // Assert
    expect(formField('หมายเลขอ้างอิง'), findsOneWidget);
    expect(formField('หมายเลขอางอิง'), findsNothing);
  });

  testWidgets('the delete button shows only for a draft', (tester) async {
    useViewport(tester, const Size(800, 1200));

    // Act / Assert: a new receipt has nothing to delete
    await _pump(tester);
    expect(_deleteButton, findsNothing);
    expect(find.byIcon(Icons.delete), findsNothing);

    // Act / Assert: a saved draft can be deleted, by a button of text
    await _pump(tester, receive: _draft());
    expect(_deleteButton, findsOneWidget);
    expect(find.widgetWithText(TextButton, 'ลบใบรับสินค้า'), findsOneWidget);

    // Act / Assert: an imported receipt cannot
    await _pump(tester, receive: _imported());
    expect(_deleteButton, findsNothing);
  });

  testWidgets('importing asks to confirm before it imports', (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pump(tester,
        receive: _draft(), items: [receipts.buildReceiveItem('r1')]);
    final button = find.byKey(const Key('import-receive'));
    expect(tester.widget(button), isA<FilledButton>());

    // Act
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settleForm(tester);

    // Assert: asked, nothing imported yet
    expect(find.text('ยืนยันนำใบรับสินค้าเข้าสต็อก?'), findsOneWidget);
    expect(_repo.imported, 0);

    // Act: decline
    await tester.tap(_confirmButtons.first);
    await settleForm(tester);

    // Assert
    expect(_repo.imported, 0);

    // Act: confirm
    await tester.tap(button);
    await settleForm(tester);
    await tester.tap(_confirmButtons.last);
    await settleForm(tester);

    // Assert
    expect(_repo.imported, 1);
  });

  testWidgets('no overflow on a phone with the keyboard up and large text',
      (tester) async {
    // Arrange
    useKeyboardPhone(tester);

    // Act
    await _pump(tester,
        receive: _draft(),
        items: [receipts.buildReceiveItem('r1')],
        textScale: 1.3);
    await enterField(tester, 'หมายเลขอ้างอิง', 'X');

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a wide screen the page is at most 640 px wide',
      (tester) async {
    // Arrange / Act
    useViewport(tester, const Size(1400, 900));
    await _pump(tester,
        receive: _draft(), items: [receipts.buildReceiveItem('r1')]);

    // Assert
    expect(tester.getSize(formField('หมายเลขอ้างอิง')).width,
        lessThanOrEqualTo(640));
    expect(tester.getSize(find.byKey(const Key('product'))).width,
        lessThanOrEqualTo(640));
  });
}

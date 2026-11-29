import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/supplier/param.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/repositories/supplier_repository.dart';
import 'package:pos/presentation/supplier/add/supplier_add_page.dart';
import 'package:pos/presentation/supplier/add/supplier_add_view_model.dart';
import 'package:pos/presentation/supplier/edit/supplier_edit_page.dart';
import 'package:pos/presentation/supplier/edit/supplier_edit_view_model.dart';

import '../../support/form_harness.dart';

/// Remembers what the supplier forms send.
class RecordingSuppliers implements SupplierRepository {
  final created = <SupplierParam>[];
  final updated = <SupplierParam>[];

  @override
  Future<Supplier> createSupplier(SupplierParam param) async {
    created.add(param);
    return _supplier(param);
  }

  @override
  Future<Supplier> updateSupplierById(
      String supplierId, SupplierParam param) async {
    updated.add(param);
    return _supplier(param);
  }

  Supplier _supplier(SupplierParam p) => Supplier(
      id: '1',
      name: p.name,
      address: p.address,
      phone: p.phone,
      taxId: p.taxId);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _supplier = Supplier(
  id: '1',
  name: 'บริษัทยา จำกัด',
  address: 'กรุงเทพฯ',
  phone: '021234567',
  taxId: '0105551234567',
);

void main() {
  late RecordingSuppliers repo;

  setUp(() {
    repo = RecordingSuppliers();
    sl.registerFactory(() => SupplierAddViewModel(supplierRepo: repo));
    sl.registerFactory(() => SupplierEditViewModel(supplierRepo: repo));
  });

  tearDown(() async => sl.reset());

  group('SupplierAddPage', () {
    Future<void> pump(WidgetTester tester,
        {Size size = const Size(800, 1200)}) async {
      useViewport(tester, size);
      await tester.pumpWidget(formApp(const SupplierAddPage()));
      await settleForm(tester);
    }

    testWidgets('the fields are labelled in Thai', (tester) async {
      await pump(tester);

      for (final label in [
        'ชื่อผู้ขาย*',
        'ที่อยู่*',
        'เบอร์โทร',
        'เลขประจำตัวผู้เสียภาษี'
      ]) {
        expect(formField(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('a blank name and a blank address are refused at the field',
        (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อผู้ขาย*', '   ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อผู้ขาย'), findsOneWidget);
      expect(find.text('กรุณากรอกที่อยู่'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('the text is trimmed before it is sent', (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อผู้ขาย*', '  ร้านยา  ');
      await enterField(tester, 'ที่อยู่*', '  เชียงใหม่ ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(repo.created.single.name, 'ร้านยา');
      expect(repo.created.single.address, 'เชียงใหม่');
    });

    testWidgets('the form clears after an add, without errors', (tester) async {
      await pump(tester);
      await enterField(tester, 'ชื่อผู้ขาย*', 'ร้านยา');
      await enterField(tester, 'ที่อยู่*', 'เชียงใหม่');

      await tapFormAction(tester, 'ยืนยัน');

      expect(repo.created, hasLength(1));
      expect(
          tester.widget<TextField>(formField('ชื่อผู้ขาย*')).controller!.text,
          isEmpty);
      expect(find.text('กรุณากรอกชื่อผู้ขาย'), findsNothing);
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await tester.pumpWidget(formApp(const SupplierAddPage(), textScale: 1.3));
      await settleForm(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      await pump(tester, size: const Size(1400, 900));

      final widths = find
          .byType(AppFormSection)
          .evaluate()
          .map((e) => tester.getSize(find.byWidget(e.widget)).width);
      expect(widths, isNotEmpty);
      expect(widths.every((w) => w <= 640), isTrue, reason: '$widths');
    });
  });

  group('SupplierEditPage', () {
    Future<void> pump(WidgetTester tester,
        {Size size = const Size(800, 1200)}) async {
      useViewport(tester, size);
      await tester.pumpWidget(formApp(SupplierEditPage(supplier: _supplier)));
      await settleForm(tester);
    }

    testWidgets('opens filled in and sends the trimmed edit', (tester) async {
      await pump(tester);
      expect(
          tester.widget<TextField>(formField('ชื่อผู้ขาย*')).controller!.text,
          'บริษัทยา จำกัด');

      await enterField(tester, 'ที่อยู่*', ' นนทบุรี ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(repo.updated.single.address, 'นนทบุรี');
    });

    testWidgets('a cleared name or address is refused at the field',
        (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อผู้ขาย*', '');
      await enterField(tester, 'ที่อยู่*', '  ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อผู้ขาย'), findsOneWidget);
      expect(find.text('กรุณากรอกที่อยู่'), findsOneWidget);
      expect(repo.updated, isEmpty);
    });

    testWidgets('an older supplier without an address can still be edited',
        (tester) async {
      useViewport(tester, const Size(800, 1200));
      final older = Supplier(
        id: '2',
        name: 'ร้านเก่า',
        address: '',
        phone: '',
        taxId: '',
      );
      await tester.pumpWidget(formApp(SupplierEditPage(supplier: older)));
      await settleForm(tester);

      await enterField(tester, 'ชื่อผู้ขาย*', 'ร้านเก่า 2');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกที่อยู่'), findsNothing);
      expect(repo.updated.single.name, 'ร้านเก่า 2');
      expect(repo.updated.single.address, '');
    });

    testWidgets('delete is a text button at the end, not a trash icon',
        (tester) async {
      await pump(tester);

      expect(
          find.widgetWithText(TextButton, 'ลบร้านขายสินค้า'), findsOneWidget);
      expect(find.byIcon(Icons.delete), findsNothing);
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await tester.pumpWidget(
          formApp(SupplierEditPage(supplier: _supplier), textScale: 1.3));
      await settleForm(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      await pump(tester, size: const Size(1400, 900));

      final widths = find
          .byType(AppFormSection)
          .evaluate()
          .map((e) => tester.getSize(find.byWidget(e.widget)).width);
      expect(widths, isNotEmpty);
      expect(widths.every((w) => w <= 640), isTrue, reason: '$widths');
    });
  });
}

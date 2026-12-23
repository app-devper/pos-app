import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/domain/model/customer/param.dart';
import 'package:pos/domain/repositories/customer_repository.dart';
import 'package:pos/presentation/customer/add/customer_add_page.dart';
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';
import 'package:pos/presentation/customer/edit/customer_edit_page.dart';
import 'package:pos/presentation/customer/edit/customer_edit_view_model.dart';

import '../../support/form_harness.dart';

/// Remembers what the customer forms send.
class RecordingCustomers implements CustomerRepository {
  final created = <CustomerParam>[];
  final updated = <CustomerParam>[];

  @override
  Future<Customer> createCustomer(CustomerParam param) async {
    created.add(param);
    return _customer;
  }

  @override
  Future<Customer> updateCustomerById(
      String customerId, CustomerParam param) async {
    updated.add(param);
    return _customer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _customer = Customer(
  id: 'c1',
  code: 'CU1',
  name: 'สมชาย',
  address: '',
  phone: '0800000000',
  email: '',
  status: 'ACTIVE',
  type: customerTypeGeneral,
);

void _expectNarrow(WidgetTester tester) {
  final widths = find
      .byType(AppFormSection)
      .evaluate()
      .map((e) => tester.getSize(find.byWidget(e.widget)).width);
  expect(widths, isNotEmpty);
  expect(widths.every((w) => w <= 640), isTrue, reason: '$widths');
}

const _name = 'ชื่อลูกค้า';
const _phone = 'โทรศัพท์';
const _email = 'อีเมล';

void main() {
  late RecordingCustomers repo;

  setUp(() {
    repo = RecordingCustomers();
    sl.registerFactory(() => CustomerAddViewModel(customerRepo: repo));
    sl.registerFactory(() => CustomerEditViewModel(customerRepo: repo));
  });

  tearDown(() async => sl.reset());

  Widget addPage({double textScale = 1}) =>
      formApp(CustomerAddPage(onBack: () {}, onAdd: (_) {}),
          textScale: textScale);

  Widget editPage({double textScale = 1}) => formApp(
      CustomerEditPage(
          customer: _customer, onBack: () {}, onEdit: () {}, onRemove: () {}),
      textScale: textScale);

  for (final isAdd in [true, false]) {
    group(isAdd ? 'CustomerAddPage' : 'CustomerEditPage', () {
      Future<void> pump(WidgetTester tester,
          {Size size = const Size(800, 1200)}) async {
        useViewport(tester, size);
        await tester.pumpWidget(isAdd ? addPage() : editPage());
        await settleForm(tester);
      }

      List<CustomerParam> sent() => isAdd ? repo.created : repo.updated;

      testWidgets('a phone of "abc" is refused at the field', (tester) async {
        await pump(tester);
        await enterField(tester, _name, 'สมชาย');

        // As a paste or a value from elsewhere would arrive: past the
        // input formatter.
        tester.widget<TextField>(formField(_phone)).controller!.text = 'abc';
        await tapFormAction(tester, 'ยืนยัน');

        expect(find.text('เบอร์โทรต้องเป็นตัวเลข 9-15 หลัก'), findsOneWidget);
        expect(sent(), isEmpty);
      });

      testWidgets('the phone field takes digits and dashes only',
          (tester) async {
        await pump(tester);

        await enterField(tester, _phone, '08a1-2');

        expect(tester.widget<TextField>(formField(_phone)).controller!.text,
            '081-2');
      });

      testWidgets('the phone field also takes a plus and brackets',
          (tester) async {
        await pump(tester);

        await enterField(tester, _phone, '+66 (8)1a-2');

        expect(tester.widget<TextField>(formField(_phone)).controller!.text,
            '+66 (8)1-2');
      });

      testWidgets('a phone of +66812345678 is accepted', (tester) async {
        await pump(tester);
        await enterField(tester, _name, 'สมชาย');

        await enterField(tester, _phone, '+66812345678');
        await tapFormAction(tester, 'ยืนยัน');

        expect(sent().single.phone, '+66812345678');
      });

      testWidgets('a phone of 081-234-5678 is accepted', (tester) async {
        await pump(tester);
        await enterField(tester, _name, 'สมชาย');

        await enterField(tester, _phone, '081-234-5678');
        await tapFormAction(tester, 'ยืนยัน');

        expect(sent().single.phone, '081-234-5678');
      });

      testWidgets('a bad email is refused at the field', (tester) async {
        await pump(tester);
        await enterField(tester, _name, 'สมชาย');

        await enterField(tester, _email, 'somchai@');
        await tapFormAction(tester, 'ยืนยัน');

        expect(find.text('รูปแบบอีเมลไม่ถูกต้อง'), findsOneWidget);
        expect(sent(), isEmpty);
      });

      testWidgets('a blank name is refused', (tester) async {
        await pump(tester);

        await enterField(tester, _name, '   ');
        await tapFormAction(tester, 'ยืนยัน');

        // The hint reads the same as the error, so ask the field itself.
        expect(tester.widget<TextField>(formField(_name)).decoration?.errorText,
            'โปรดระบุชื่อลูกค้า');
        expect(sent(), isEmpty);
      });

      testWidgets('the text is trimmed before it is sent', (tester) async {
        await pump(tester);

        await enterField(tester, _name, '  สมหญิง  ');
        await enterField(tester, 'ที่อยู่', ' เชียงใหม่ ');
        await enterField(tester, _email, ' a@b.co ');
        await tapFormAction(tester, 'ยืนยัน');

        expect(sent().single.name, 'สมหญิง');
        expect(sent().single.address, 'เชียงใหม่');
        expect(sent().single.email, 'a@b.co');
      });

      testWidgets('the type dropdown looks like the text fields',
          (tester) async {
        await pump(tester);

        final dropdown = find.byType(DropdownButtonFormField<ItemType>);
        final text = drawnDecoration(tester, formField(_name));
        final drawn = drawnDecoration(tester, dropdown);

        expect(drawn.filled, isTrue);
        expect(drawn.fillColor, text.fillColor);
        expect(drawn.enabledBorder, text.enabledBorder);
        expect(drawn.focusedBorder, text.focusedBorder);
        expect(drawn.errorBorder, text.errorBorder);
      });

      testWidgets('does not overflow with a keyboard up and large text',
          (tester) async {
        useKeyboardPhone(tester);
        await tester.pumpWidget(
            isAdd ? addPage(textScale: 1.3) : editPage(textScale: 1.3));
        await settleForm(tester);

        expect(tester.takeException(), isNull);
      });

      testWidgets('is at most 640 px wide on a wide screen', (tester) async {
        await pump(tester, size: const Size(1400, 900));

        _expectNarrow(tester);
      });
    });
  }
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/order/detail/bill_customer_dialog.dart';
import '../../../support/form_harness.dart';

void main() {
  BillCustomerEntry? result;
  var answered = false;

  setUp(() {
    result = null;
    answered = false;
  });

  Future<void> open(
    WidgetTester tester, {
    String name = '',
    String address = '',
  }) async {
    useViewport(tester, const Size(800, 1200));
    await tester.pumpWidget(formApp(Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          result = await showBillCustomerDialog(
            context,
            name: name,
            address: address,
          );
          answered = true;
        },
        child: const Text('เปิด'),
      ),
    )));
    await tester.tap(find.text('เปิด'));
    await settleForm(tester);
  }

  testWidgets('a blank name and address are refused at the field',
      (tester) async {
    await open(tester);

    await enterField(tester, 'ชื่อลูกค้า*', '   ');
    await tapFormAction(tester, 'ยืนยัน');

    expect(find.text('กรุณากรอกชื่อลูกค้า'), findsOneWidget);
    expect(find.text('กรุณากรอกที่อยู่'), findsOneWidget);
    expect(answered, isFalse);
  });

  testWidgets('sends the name and address trimmed', (tester) async {
    await open(tester);

    await enterField(tester, 'ชื่อลูกค้า*', '  สมชาย ');
    await enterField(tester, 'ที่อยู่*', ' เชียงใหม่  ');
    await tapFormAction(tester, 'ยืนยัน');

    expect(result?.name, 'สมชาย');
    expect(result?.address, 'เชียงใหม่');
  });

  testWidgets('opens filled in, and ยกเลิก answers nothing', (tester) async {
    await open(tester, name: 'สมศรี', address: 'ภูเก็ต');
    expect(tester.widget<TextField>(formField('ชื่อลูกค้า*')).controller!.text,
        'สมศรี');

    await tapFormAction(tester, 'ยกเลิก');

    expect(answered, isTrue);
    expect(result, isNull);
  });

  testWidgets('a tap on the barrier does not close it', (tester) async {
    await open(tester);

    await tester.tapAt(const Offset(5, 5));
    await settleForm(tester);

    expect(find.text('ข้อมูลลูกค้า'), findsOneWidget);
    expect(answered, isFalse);
  });
}

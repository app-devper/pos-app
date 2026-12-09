// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/presentation/home/main/compliance_dialog.dart';
import '../../../support/form_harness.dart';

void main() {
  testWidgets('a tap on the barrier does not close the form', (tester) async {
    useViewport(tester, const Size(1000, 900));
    await tester.pumpWidget(formApp(Builder(
      builder: (context) => TextButton(
        onPressed: () => showComplianceDialog(
          context,
          onSaved: ({
            required patientId,
            required prescriberName,
            required pharmacistName,
          }) {},
        ),
        child: const Text('เปิด'),
      ),
    )));
    await tester.tap(find.text('เปิด'));
    await settleForm(tester);
    await enterField(tester, 'ชื่อ/รหัสผู้ป่วย', 'HN1');

    await tester.tapAt(const Offset(5, 5));
    await settleForm(tester);

    expect(find.text('ข้อมูลยาควบคุม'), findsOneWidget);
    expect(
        tester
            .widget<TextField>(formField('ชื่อ/รหัสผู้ป่วย'))
            .controller!
            .text,
        'HN1');
  });
}

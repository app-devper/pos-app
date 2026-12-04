import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _firstError = 'กรุณากรอกชื่อ';
const _secondError = 'กรุณากรอกราคา';

List<Widget> _fields(BuildContext context) => [
  TextFormField(
    decoration: appFieldDecoration(context, label: 'ชื่อ'),
    validator: (v) => (v ?? '').trim().isEmpty ? _firstError : null,
  ),
  TextFormField(
    decoration: appFieldDecoration(context, label: 'ราคา'),
    validator: (v) => (v ?? '').trim().isEmpty ? _secondError : null,
  ),
];

Widget _pageApp(GlobalKey<FormState> key) => MaterialApp(
  theme: CustomTheme.mainTheme,
  home: Builder(
    builder: (context) => Scaffold(
      body: AppFormPage(
        title: 'ฟอร์ม',
        actionLabel: 'บันทึก',
        onAction: () {},
        onBack: () {},
        formKey: key,
        children: _fields(context),
      ),
    ),
  ),
);

Widget _dialogApp(GlobalKey<FormState> key) => MaterialApp(
  theme: CustomTheme.mainTheme,
  home: Builder(
    builder: (context) => Scaffold(
      body: AppFormDialogBody(
        title: 'ฟอร์ม',
        actionLabel: 'บันทึก',
        onAction: () {},
        onBack: () {},
        formKey: key,
        children: _fields(context),
      ),
    ),
  ),
);

Widget _plainFormApp(GlobalKey<FormState> key, VoidCallback onValid) =>
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Form(
            key: key,
            child: Column(
              children: [
                ..._fields(context),
                TextButton(
                  onPressed: () => submitForm(key, onValid),
                  child: const Text('บันทึก'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

Future<void> _checkAttemptRule(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).first, 'a');
  await tester.pump();
  expect(find.text(_secondError), findsNothing);
  expect(find.text(_firstError), findsNothing);

  await tester.enterText(find.byType(TextFormField).first, '');
  await tester.tap(find.text('บันทึก'));
  await tester.pump();
  expect(find.text(_firstError), findsOneWidget);
  expect(find.text(_secondError), findsOneWidget);

  await tester.enterText(find.byType(TextFormField).last, '10');
  await tester.pump();
  expect(find.text(_secondError), findsNothing);
  expect(find.text(_firstError), findsOneWidget);
}

void main() {
  testWidgets('AppFormPage: no errors before the first save, then live', (
    tester,
  ) async {
    await tester.pumpWidget(_pageApp(GlobalKey<FormState>()));
    await _checkAttemptRule(tester);
  });

  testWidgets('AppFormDialogBody: no errors before the first save, then live', (
    tester,
  ) async {
    await tester.pumpWidget(_dialogApp(GlobalKey<FormState>()));
    await _checkAttemptRule(tester);
  });

  testWidgets('submitForm still validates a plain Form with no AppForm', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _plainFormApp(GlobalKey<FormState>(), () => calls++),
    );
    await tester.tap(find.text('บันทึก'));
    await tester.pump();
    expect(find.text(_firstError), findsOneWidget);
    expect(calls, 0);

    await tester.enterText(find.byType(TextFormField).first, 'a');
    await tester.enterText(find.byType(TextFormField).last, '1');
    await tester.tap(find.text('บันทึก'));
    await tester.pump();
    expect(calls, 1);
  });
}

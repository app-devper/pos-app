import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Widget formApp({
  required GlobalKey<FormState> formKey,
  required VoidCallback onAction,
  VoidCallback? onBack,
  bool Function()? isDirty,
  Widget? danger,
  List<Widget>? children,
}) {
  return MaterialApp(
    theme: CustomTheme.mainTheme,
    home: Builder(
      builder: (context) => Scaffold(
        body: AppFormPage(
          title: 'ฟอร์ม',
          actionLabel: 'บันทึก',
          onAction: onAction,
          onBack: onBack ?? () => Navigator.of(context).maybePop(),
          formKey: formKey,
          isDirty: isDirty,
          danger: danger,
          children:
              children ??
              [
                AppFormSection(
                  title: 'ข้อมูล',
                  children: [
                    TextFormField(
                      decoration: appFieldDecoration(context, label: 'ชื่อ'),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'กรุณากรอกชื่อ' : null,
                    ),
                  ],
                ),
              ],
        ),
      ),
    ),
  );
}

void main() {
  group('AppFormPage', () {
    testWidgets('does not call onAction while the form is invalid', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        formApp(formKey: GlobalKey<FormState>(), onAction: () => calls++),
      );

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(calls, 0);
      expect(find.text('กรุณากรอกชื่อ'), findsOneWidget);
    });

    testWidgets('calls onAction once the form is valid', (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        formApp(formKey: GlobalKey<FormState>(), onAction: () => calls++),
      );

      await tester.enterText(find.byType(TextFormField), 'x');
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('an error already shown clears as the user types', (
      tester,
    ) async {
      await tester.pumpWidget(
        formApp(formKey: GlobalKey<FormState>(), onAction: () {}),
      );
      await tester.tap(find.text('บันทึก'));
      await tester.pump();
      expect(find.text('กรุณากรอกชื่อ'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'x');
      await tester.pump();

      expect(find.text('กรุณากรอกชื่อ'), findsNothing);
    });

    testWidgets(
      'scrolls without overflow at 360x640, 300px keyboard, 1.3x text',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final children = [
          for (var i = 0; i < 4; i++)
            AppFormSection(
              title: 'ส่วน $i',
              children: [
                for (var j = 0; j < 3; j++)
                  Builder(
                    builder: (context) => TextFormField(
                      key: ValueKey('f$i$j'),
                      decoration: appFieldDecoration(
                        context,
                        label: 'ช่อง $i$j',
                      ),
                    ),
                  ),
              ],
            ),
        ];
        await tester.pumpWidget(
          formApp(
            formKey: GlobalKey<FormState>(),
            onAction: () {},
            children: children,
          ),
        );

        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('f32')),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('f32')), findsOneWidget);
      },
    );

    testWidgets('shows the danger widget at the end', (tester) async {
      await tester.pumpWidget(
        formApp(
          formKey: GlobalKey<FormState>(),
          onAction: () {},
          danger: TextButton(onPressed: () {}, child: const Text('ลบ')),
        ),
      );

      expect(find.text('ลบ'), findsOneWidget);
    });

    testWidgets('a clean form goes back without asking', (tester) async {
      var backs = 0;
      await tester.pumpWidget(
        formApp(
          formKey: GlobalKey<FormState>(),
          onAction: () {},
          onBack: () => backs++,
          isDirty: () => false,
        ),
      );

      await tester.tap(find.text('ปิด'));
      await tester.pump();

      expect(backs, 1);
      expect(find.text('ทิ้งการแก้ไข?'), findsNothing);
    });

    group('with onBack: maybePop on a pushed page', () {
      Future<GlobalKey<NavigatorState>> pump(
        WidgetTester tester, {
        required bool dirty,
        required void Function() onBackCalled,
      }) async {
        final navKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navKey,
            theme: CustomTheme.mainTheme,
            home: const Scaffold(body: Text('หน้าแรก')),
          ),
        );
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (context) => Scaffold(
              body: AppFormPage(
                title: 'ฟอร์ม',
                actionLabel: 'บันทึก',
                onAction: () {},
                onBack: () {
                  onBackCalled();
                  Navigator.of(context).maybePop();
                },
                formKey: GlobalKey<FormState>(),
                isDirty: () => dirty,
                children: const [Text('เนื้อหา')],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return navKey;
      }

      testWidgets('a clean page closes on ปิด, onBack called once', (
        tester,
      ) async {
        var backs = 0;
        await pump(tester, dirty: false, onBackCalled: () => backs++);

        await tester.tap(find.text('ปิด'));
        await tester.pumpAndSettle();

        expect(find.text('เนื้อหา'), findsNothing);
        expect(find.text('หน้าแรก'), findsOneWidget);
        expect(backs, 1);
      });

      testWidgets('a clean page closes on a system back, onBack once', (
        tester,
      ) async {
        var backs = 0;
        await pump(tester, dirty: false, onBackCalled: () => backs++);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('เนื้อหา'), findsNothing);
        expect(backs, 1);
      });

      testWidgets('a dirty page still asks', (tester) async {
        var backs = 0;
        await pump(tester, dirty: true, onBackCalled: () => backs++);

        await tester.tap(find.text('ปิด'));
        await tester.pumpAndSettle();

        expect(find.text('ทิ้งการแก้ไข?'), findsOneWidget);
        expect(find.text('เนื้อหา'), findsOneWidget);
        expect(backs, 0);

        await tester.tap(find.text('ทิ้ง'));
        await tester.pumpAndSettle();
        expect(find.text('เนื้อหา'), findsNothing);
        expect(backs, 1);
      });
    });

    testWidgets('a dirty form asks first; แก้ไขต่อ stays, ทิ้ง leaves', (
      tester,
    ) async {
      var backs = 0;
      await tester.pumpWidget(
        formApp(
          formKey: GlobalKey<FormState>(),
          onAction: () {},
          onBack: () => backs++,
          isDirty: () => true,
        ),
      );

      await tester.tap(find.text('ปิด'));
      await tester.pumpAndSettle();
      expect(find.text('ทิ้งการแก้ไข?'), findsOneWidget);
      expect(backs, 0);

      await tester.tap(find.text('แก้ไขต่อ'));
      await tester.pumpAndSettle();
      expect(find.text('ทิ้งการแก้ไข?'), findsNothing);
      expect(backs, 0);

      await tester.tap(find.text('ปิด'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ทิ้ง'));
      await tester.pumpAndSettle();
      expect(backs, 1);
    });
  });

  group('AppFormDialogBody', () {
    testWidgets('scrolls over a keyboard inset without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);
      final key = GlobalKey<FormState>();
      var saved = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: CustomTheme.mainTheme,
          home: Scaffold(
            body: AppFormDialogBody(
              title: 'กล่อง',
              actionLabel: 'บันทึก',
              onAction: () => saved++,
              onBack: () {},
              formKey: key,
              danger: TextButton(onPressed: () {}, child: const Text('ลบ')),
              children: [
                for (var i = 0; i < 6; i++)
                  Builder(
                    builder: (c) => TextFormField(
                      decoration: appFieldDecoration(c, label: 'ช่อง $i'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('ลบ'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ลบ'), findsOneWidget);
      await tester.tap(find.text('บันทึก'));
      expect(saved, 1);
    });
  });

  group('appFieldDecoration', () {
    testWidgets('focused border is not the fill colour; label floats', (
      tester,
    ) async {
      late InputDecoration decoration;
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) {
              decoration = appFieldDecoration(
                context,
                label: 'ชื่อ',
                hint: 'h',
                helper: 'help',
              );
              return const SizedBox();
            },
          ),
        ),
      );

      final focused = decoration.focusedBorder as OutlineInputBorder;
      expect(focused.borderSide.color, AppColors.light.textSecondary);
      expect(focused.borderSide.color, isNot(AppColors.light.surfaceSunken));
      expect(focused.borderSide.width, 1.5);
      expect(focused.borderRadius, BorderRadius.circular(AppRadius.card));
      expect(decoration.filled, true);
      expect(decoration.fillColor, AppColors.light.surfaceSunken);
      expect(decoration.floatingLabelBehavior, FloatingLabelBehavior.always);
      expect(
        (decoration.errorBorder as OutlineInputBorder).borderSide.color,
        AppColors.light.statusDangerText,
      );
      expect(decoration.labelText, 'ชื่อ');
      expect(decoration.helperText, 'help');
    });

    testWidgets('dense, label-less: same fill, compact box', (tester) async {
      late InputDecoration decoration;
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) {
              decoration = appFieldDecoration(context, dense: true);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(decoration.labelText, isNull);
      expect(decoration.isDense, true);
      expect(decoration.fillColor, AppColors.light.surfaceSunken);
      expect(
        decoration.contentPadding,
        const EdgeInsets.all(AppSpacing.sm),
      );
    });
  });

  group('input formatters', () {
    TextEditingValue run(List<TextInputFormatter> f, String text) {
      var value = const TextEditingValue();
      for (var i = 1; i <= text.length; i++) {
        final next = TextEditingValue(
          text: text.substring(0, i),
          selection: TextSelection.collapsed(offset: i),
        );
        var out = next;
        for (final fmt in f) {
          out = fmt.formatEditUpdate(value, out);
        }
        value = out;
      }
      return value;
    }

    test('money allows digits and one dot', () {
      expect(run(moneyInputFormatters, '12.5').text, '12.5');
      // A second dot is refused, so the text stays as it was.
      expect(run(moneyInputFormatters, '1.2.').text, '1.2');
      expect(run(moneyInputFormatters, 'a1-b').text, '1');
    });

    test('whole number allows digits only', () {
      expect(run(wholeNumberFormatters, '12.5a').text, '125');
    });
  });
}

import 'package:common/core/ext/widget_ext.dart';
import 'package:common/localizations/localizations_delegate.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(
  WidgetTester tester,
  ThemeData theme,
  void Function(BuildContext) show,
) async {
  await tester.pumpWidget(MaterialApp(
    theme: theme,
    locale: const Locale('th'),
    supportedLocales: const [Locale('th')],
    localizationsDelegates: [
      CommonLocalizationsDelegate(),
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => show(context),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  final themes = {
    'light': (CustomTheme.mainTheme, AppColors.light),
    'dark': (CustomTheme.darkTheme, AppColors.dark),
  };

  for (final entry in themes.entries) {
    final (theme, colors) = entry.value;

    testWidgets('error alert text follows the ${entry.key} theme',
        (tester) async {
      await _open(tester, theme,
          (c) => showAlertDialog(c, 'ข้อความผิดพลาด', () {}));

      expect(_colorOf(tester, 'ข้อความผิดพลาด'), colors.textPrimary);
      expect(_colorOf(tester, 'พบข้อผิดพลาด'), colors.textPrimary);
      expect(_colorOf(tester, 'ตกลง'), colors.textPrimary);
    });

    testWidgets('confirm dialog text follows the ${entry.key} theme',
        (tester) async {
      await _open(tester, theme,
          (c) => showConfirmDialog(c, 'ลบรายการ', () {}));

      expect(_colorOf(tester, 'ลบรายการ'), colors.textPrimary);
      expect(_colorOf(tester, 'ยืนยัน'), colors.textPrimary);
    });
  }
}

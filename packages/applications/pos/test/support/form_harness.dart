// What the form page tests share: the app shell with Thai strings and a text
// scale, field lookup by label, the title bar action, and the viewport.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'app_languages.dart';

Widget formApp(Widget page, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(body: page),
    );

/// [formApp] for a page that is a Scaffold of its own.
Widget formPageApp(Widget page, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: page,
    );

Future<void> settleForm(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5));

Finder formField(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

Future<void> enterField(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(formField(label));
  await tester.pump();
  await tester.enterText(formField(label), text);
  await tester.pump();
}

Future<void> tapFormAction(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(TextButton, label));
  await settleForm(tester);
}

void useViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A phone with its keyboard up and large text: the worst case a form scrolls
/// through.
void useKeyboardPhone(WidgetTester tester) {
  useViewport(tester, const Size(360, 640));
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  addTearDown(tester.view.resetViewInsets);
}

/// The decoration [field]'s InputDecorator draws, the theme applied.
InputDecoration drawnDecoration(WidgetTester tester, Finder field) {
  final decorator = tester.widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)));
  return decorator.decoration
      .applyDefaults(Theme.of(tester.element(field)).inputDecorationTheme);
}

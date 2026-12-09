// Every text field in the app looks the same: the fields the pos, common
// and um builders make, and a bare TextField on the theme alone, all match
// the form kit's appFieldDecoration (its fill, corners, focus and error).

import 'package:common/core/ext/widget_ext.dart' as common;
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/presentation/core/core_widget.dart' as pos;
import 'package:um/presentation/core/widget/build_widget.dart' as um;

/// The decoration [field]'s InputDecorator draws, with the theme applied.
InputDecoration _drawn(WidgetTester tester, Finder field) {
  final decorator = tester.widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)));
  return decorator.decoration.applyDefaults(
      Theme.of(tester.element(field)).inputDecorationTheme);
}

void _expectKitStyle(WidgetTester tester, Finder field, String name) {
  final kit = appFieldDecoration(tester.element(field), label: 'x');
  final drawn = _drawn(tester, field);
  expect(drawn.filled, isTrue, reason: name);
  expect(drawn.fillColor, kit.fillColor, reason: '$name fill');
  expect(drawn.enabledBorder, kit.enabledBorder, reason: '$name enabled');
  expect(drawn.focusedBorder, kit.focusedBorder, reason: '$name focused');
  expect(drawn.errorBorder, kit.errorBorder, reason: '$name error');
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('every builder\'s field matches the kit (dark=$dark)',
        (tester) async {
      final node = FocusNode();
      final next = FocusNode();
      addTearDown(node.dispose);
      addTearDown(next.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: dark ? CustomTheme.darkTheme : CustomTheme.mainTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ListView(
              children: [
                TextField(
                  key: const Key('pos'),
                  decoration: pos.buildInputDecoration(
                      context: context, labelText: 'a', hintText: ''),
                ),
                KeyedSubtree(
                  key: const Key('common'),
                  child: common.buildTextFormField(context, node,
                      TextEditingController(), 'b', TextInputType.text, next),
                ),
                KeyedSubtree(
                  key: const Key('um'),
                  child: um.buildTextFormField(context, true, FocusNode(),
                      TextEditingController(), 'c', TextInputType.text,
                      FocusNode()),
                ),
                const TextField(
                    key: Key('bare'),
                    decoration: InputDecoration(labelText: 'd')),
              ],
            ),
          ),
        ),
      ));

      for (final name in ['pos', 'common', 'um', 'bare']) {
        _expectKitStyle(tester, find.byKey(Key(name)), name);
      }
    });
  }
}

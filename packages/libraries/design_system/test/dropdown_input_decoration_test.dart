// A dropdown looks like a text field: the same fill, corners, and enabled,
// focused and error borders.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:design_system/design_system.dart';

import 'support.dart';

InputDecoration _decorationOf(WidgetTester tester, Finder field) => tester
    .widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)),
    )
    .decoration;

void main() {
  testWidgets('a dropdown has the decoration of an app text field', (
    tester,
  ) async {
    // Arrange
    await tester.pumpWidget(
      themed(
        Builder(
          builder: (context) => Column(
            children: [
              DropdownInput<String>(
                key: const Key('dropdown'),
                hintText: 'ชื่อ',
                options: const ['a'],
                value: null,
                getLabel: (v) => v,
                onChanged: (_) {},
              ),
              TextFormField(
                key: const Key('text'),
                decoration: appFieldDecoration(context, label: 'ชื่อ'),
              ),
            ],
          ),
        ),
      ),
    );

    // Act
    final dropdown = _decorationOf(tester, find.byKey(const Key('dropdown')));
    final text = _decorationOf(tester, find.byKey(const Key('text')));

    // Assert
    expect(dropdown.filled, text.filled);
    expect(dropdown.fillColor, text.fillColor);
    expect(dropdown.enabledBorder, text.enabledBorder);
    expect(dropdown.focusedBorder, text.focusedBorder);
    expect(dropdown.errorBorder, text.errorBorder);
    expect(dropdown.focusedErrorBorder, text.focusedErrorBorder);
    expect(dropdown.floatingLabelBehavior, text.floatingLabelBehavior);
  });

  testWidgets('a disabled dropdown keeps the fill and is not enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      themed(
        DropdownInput<String>(
          hintText: 'ชื่อ',
          options: const ['a'],
          value: null,
          enable: false,
          getLabel: (v) => v,
          onChanged: (_) {},
        ),
      ),
    );

    final decoration = _decorationOf(
      tester,
      find.byType(DropdownInput<String>),
    );

    expect(decoration.enabled, isFalse);
    expect(decoration.filled, isTrue);
  });
}

// scrollUntilShown: a list scrolls until the row shows, and a list that is
// not there at all (an empty list shows an empty state instead) answers
// "not shown" rather than failing to find something to scroll.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import '../../e2e/support/robots/scroll.dart';

void main() {
  testWidgets('no list to scroll: the row is not shown', (tester) async {
    // Arrange
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: Center(child: Text('ยังไม่มีลูกค้า')))));

    // Act
    final shown = await scrollUntilShown(
        tester, find.byType(Scrollable), find.text('E2E customer'),
        what: 'the customer');

    // Assert
    expect(shown, isFalse);
  });

  testWidgets('a long list scrolls to its row', (tester) async {
    // Arrange
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          for (var i = 0; i < 60; i++) ListTile(title: Text('row $i')),
        ]),
      ),
    ));

    // Act
    final shown = await scrollUntilShown(
        tester, find.byType(Scrollable), find.text('row 55'),
        what: 'row 55');

    // Assert
    expect(shown, isTrue);
  });
}

// Flutter imports:
import 'package:flutter/semantics.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

/// Whether an open menu shows [label] as a text node of its own: a node
/// labelled exactly [label], with no children, directly inside a menu item.
/// Flutter web writes a bare menu item's label only as an aria-label, which
/// Maestro and some screen readers on the web do not read as text.
bool hasReadableOption(WidgetTester tester, String label) {
  var found = false;
  bool visit(SemanticsNode node) {
    if (node.label == label &&
        node.childrenCount == 0 &&
        node.getSemanticsData().role != SemanticsRole.menuItem &&
        node.parent?.getSemanticsData().role == SemanticsRole.menuItem) {
      found = true;
    }
    node.visitChildren(visit);
    return true;
  }

  for (final view in tester.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) visit(root);
  }
  return found;
}

/// The name the closed [dropdown] is read by: the label of its tappable
/// node, which holds the chosen option's text only while that text is not a
/// node of its own.
String closedDropdownName(WidgetTester tester, Finder dropdown) {
  final node = tester.getSemantics(dropdown);
  String? tappable;
  bool visit(SemanticsNode n) {
    if (tappable == null && n.getSemanticsData().hasAction(SemanticsAction.tap)) {
      tappable = n.label;
    }
    n.visitChildren(visit);
    return tappable == null;
  }

  visit(node);
  return tappable ?? '';
}

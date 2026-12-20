// Flutter imports:
import 'package:flutter/material.dart';

/// An option of a plain dropdown, [value] shown as [label].
///
/// Flutter web writes a menu item's own label only as an aria-label, which
/// Maestro and some screen readers on the web do not read as text; the name
/// is a plain node of its own inside the item (as design_system's
/// DropdownInput does). [overflow] clips a label too long for a narrow menu.
DropdownMenuItem<T> readableOption<T>(T value, String label,
        {TextOverflow? overflow}) =>
    DropdownMenuItem<T>(
      value: value,
      child: Semantics(
        container: true,
        label: label,
        excludeSemantics: true,
        child: Text(label, overflow: overflow),
      ),
    );

/// What a closed dropdown shows for each of [labels], in the order of its
/// options: plain text, which the dropdown's button reads as its name. A
/// [readableOption]'s own node would leave the button without one.
List<Widget> chosenLabels(Iterable<String> labels, {TextOverflow? overflow}) =>
    [for (final label in labels) Text(label, overflow: overflow)];

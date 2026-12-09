// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:flutter/material.dart';

const int _sides = 2;

/// Border of each side plus the divider: kept clear of the width.
const double _borderWidths = 4;
const double _minHeight = 48;

/// The stock adjustment's choice: add stock (เพิ่มสต็อก) or take it
/// (ลดสต็อก). Each side carries its text as its semantics identifier too:
/// the web writes a toggle's name only as an aria-label, never as text, so
/// an end-to-end test on the web finds it by that.
class StockDirectionToggle extends StatelessWidget {
  final bool isIncrease;
  final ValueChanged<bool> onChanged;

  const StockDirectionToggle({
    super.key,
    required this.isIncrease,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Each side takes half the width, so large text on a phone wraps instead
    // of pushing the toggle past the edge.
    return LayoutBuilder(
      builder: (context, box) => ToggleButtons(
        isSelected: [isIncrease, !isIncrease],
        onPressed: (index) => onChanged(index == 0),
        borderRadius: BorderRadius.circular(AppRadius.md),
        constraints: BoxConstraints(
          minWidth: (box.maxWidth - _borderWidths) / _sides,
          maxWidth: (box.maxWidth - _borderWidths) / _sides,
          minHeight: _minHeight,
        ),
        children: const [_Side('เพิ่มสต็อก'), _Side('ลดสต็อก')],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  final String label;

  const _Side(this.label);

  @override
  Widget build(BuildContext context) => Semantics(
        identifier: label,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
}

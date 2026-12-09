// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/radius.dart';
import 'package:design_system/widgets/app_form.dart';

class DropdownInput<T> extends StatelessWidget {
  final String hintText;
  final List<T> options;
  final T? value;
  final String Function(T) getLabel;
  final void Function(T?) onChanged;
  final bool enable;

  /// Shown at the field once the user has touched the form, or on save.
  final String? Function(T?)? validator;

  /// Replaces the default, which is `appFieldDecoration` labelled [hintText]:
  /// the same look as a text field.
  final InputDecoration? decoration;

  const DropdownInput({
    super.key,
    this.hintText = '',
    this.options = const [],
    required this.getLabel,
    required this.value,
    required this.onChanged,
    this.enable = true,
    this.validator,
    this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      isDense: false,
      isExpanded: true,
      elevation: 1,
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      validator: validator,
      decoration: decoration ??
          appFieldDecoration(context, label: hintText).copyWith(
            enabled: enable,
          ),
      dropdownColor: AppColors.of(context).surfaceRaised,
      borderRadius: BorderRadius.circular(AppRadius.card),
      initialValue: value,
      // The closed dropdown shows the chosen option as plain text, read with
      // the field's label.
      selectedItemBuilder: (_) =>
          options.map((T value) => Text(getLabel(value))).toList(),
      items: options.map((T value) {
        return DropdownMenuItem<T>(
          alignment: Alignment.centerLeft,
          value: value,
          // Flutter web writes a menu item's label only as an aria-label;
          // the option's name in a node of its own is written as text.
          child: Semantics(
            container: true,
            label: getLabel(value),
            excludeSemantics: true,
            child: Text(getLabel(value)),
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (enable) {
          onChanged.call(value);
        }
      },
    );
  }
}

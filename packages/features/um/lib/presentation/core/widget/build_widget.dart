import 'package:design_system/widgets/app_form.dart';
// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

void fieldFocusChange(
  BuildContext context,
  FocusNode currentFocus,
  FocusNode nextFocus,
) {
  currentFocus.unfocus();
  FocusScope.of(context).requestFocus(nextFocus);
}

/// A form field's decoration: the form kit's one field style.
InputDecoration buildInputDecoration(
  BuildContext context,
  String labelText, {
  Widget? suffixIcon,
}) =>
    appFieldDecoration(context, label: labelText, suffix: suffixIcon);

SizedBox buildPasswordField(
  BuildContext context,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  FocusNode nextNode,
) {
  Size size = MediaQuery.of(context).size;
  final colors = AppColors.of(context);
  final state = useState(true);
  return SizedBox(
    width: size.width,
    child: TextFormField(
      focusNode: focusNode,
      controller: controller,
      obscureText: state.value,
      keyboardType: TextInputType.visiblePassword,
      decoration: buildInputDecoration(
        context,
        labelText,
        suffixIcon: IconButton(
          icon: state.value ? const Icon(Icons.visibility_off) : const Icon(Icons.visibility),
          color: colors.textHint,
          onPressed: () {
            state.value = !state.value;
          },
        ),
      ),
      cursorColor: colors.textHint,
      onFieldSubmitted: (term) {
        fieldFocusChange(context, focusNode, nextNode);
      },
    ),
  );
}

SizedBox buildTextFormField(
  BuildContext context,
  bool enabled,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  TextInputType textInputType,
  FocusNode nextNode,
) {
  final Size size = MediaQuery.of(context).size;
  final colors = AppColors.of(context);
  return SizedBox(
    width: size.width,
    child: TextFormField(
      enabled: enabled,
      focusNode: focusNode,
      controller: controller,
      keyboardType: textInputType,
      decoration: buildInputDecoration(context, labelText),
      cursorColor: colors.textHint,
      onFieldSubmitted: (term) {
        fieldFocusChange(context, focusNode, nextNode);
      },
    ),
  );
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/app_form.dart';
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

/// A password field: hidden, with a toggle to show it.
class PasswordField extends HookWidget {
  final FocusNode focusNode;
  final TextEditingController controller;
  final String labelText;
  final FocusNode nextNode;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;

  const PasswordField({
    super.key,
    required this.focusNode,
    required this.controller,
    required this.labelText,
    required this.nextNode,
    this.validator,
    this.textInputAction = TextInputAction.next,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hidden = useState(true);
    return TextFormField(
      focusNode: focusNode,
      controller: controller,
      obscureText: hidden.value,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: textInputAction,
      validator: validator,
      decoration: buildInputDecoration(
        context,
        labelText,
        suffixIcon: IconButton(
          tooltip: hidden.value ? 'แสดงรหัสผ่าน' : 'ซ่อนรหัสผ่าน',
          icon: Icon(hidden.value ? Icons.visibility_off : Icons.visibility),
          color: colors.textHint,
          onPressed: () => hidden.value = !hidden.value,
        ),
      ),
      cursorColor: colors.textHint,
      onFieldSubmitted: (term) =>
          fieldFocusChange(context, focusNode, nextNode),
    );
  }
}

Widget buildPasswordField(
  BuildContext context,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  FocusNode nextNode, {
  FormFieldValidator<String>? validator,
  TextInputAction textInputAction = TextInputAction.next,
}) {
  return PasswordField(
    focusNode: focusNode,
    controller: controller,
    labelText: labelText,
    nextNode: nextNode,
    validator: validator,
    textInputAction: textInputAction,
  );
}

Widget buildTextFormField(
  BuildContext context,
  bool enabled,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  TextInputType textInputType,
  FocusNode nextNode, {
  FormFieldValidator<String>? validator,
  TextInputAction textInputAction = TextInputAction.next,
}) {
  final colors = AppColors.of(context);
  return TextFormField(
    enabled: enabled,
    focusNode: focusNode,
    controller: controller,
    keyboardType: textInputType,
    textInputAction: textInputAction,
    validator: validator,
    decoration: buildInputDecoration(context, labelText),
    cursorColor: colors.textHint,
    onFieldSubmitted: (term) => fieldFocusChange(context, focusNode, nextNode),
  );
}

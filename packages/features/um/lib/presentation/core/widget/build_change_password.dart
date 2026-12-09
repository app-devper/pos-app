// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/buttons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/user/param.dart';
import 'package:um/hooks/use_change_password.dart';
import 'package:um/presentation/core/widget/build_widget.dart';

/// The change-password form's state: its fields, their order and the save.
class ChangePasswordForm {
  final GlobalKey<FormState> formKey;
  final TextEditingController oldPassword;
  final TextEditingController newPassword;
  final TextEditingController confirmPassword;
  final FocusNode oldNode;
  final FocusNode newNode;
  final FocusNode confirmNode;
  final FocusNode viewNode;
  final Function(ChangePasswordParam) _change;

  const ChangePasswordForm({
    required this.formKey,
    required this.oldPassword,
    required this.newPassword,
    required this.confirmPassword,
    required this.oldNode,
    required this.newNode,
    required this.confirmNode,
    required this.viewNode,
    required Function(ChangePasswordParam) change,
  }) : _change = change;

  bool get isDirty =>
      oldPassword.text.isNotEmpty ||
      newPassword.text.isNotEmpty ||
      confirmPassword.text.isNotEmpty;

  /// Sends the change once every field is valid.
  void submit() {
    markFormAttempted(formKey);
    if (!(formKey.currentState?.validate() ?? false)) return;
    _change(ChangePasswordParam(
      oldPassword: oldPassword.text,
      newPassword: newPassword.text,
    ));
  }

  /// The three fields, errors at each one.
  List<Widget> buildFields(BuildContext context) => [
        buildPasswordField(
          context,
          oldNode,
          oldPassword,
          "รหัสผ่านเดิม*",
          newNode,
          validator: (v) => FormValidators.required(v, 'รหัสผ่านเดิม'),
        ),
        buildPasswordField(
          context,
          newNode,
          newPassword,
          "รหัสผ่านใหม่*",
          confirmNode,
          validator: (v) =>
              FormValidators.required(v, 'รหัสผ่านใหม่') ??
              FormValidators.password(v),
        ),
        buildPasswordField(
          context,
          confirmNode,
          confirmPassword,
          "ยืนยันรหัสผ่านใหม่*",
          viewNode,
          textInputAction: TextInputAction.done,
          validator: (v) =>
              FormValidators.required(v, 'ยืนยันรหัสผ่านใหม่') ??
              FormValidators.matches(
                  v, newPassword.text, 'รหัสผ่านใหม่ไม่ตรงกัน'),
        ),
      ];
}

/// [onSuccess] runs after the password changed and the fields were emptied.
ChangePasswordForm useChangePasswordForm(
  BuildContext context, {
  required VoidCallback onSuccess,
}) {
  final formKey = useMemoized(() => GlobalKey<FormState>());
  final oldPassword = useTextEditingController();
  final newPassword = useTextEditingController();
  final confirmPassword = useTextEditingController();

  final change = useChangePassword(context, onSuccess: (bool changed) {
    oldPassword.clear();
    newPassword.clear();
    confirmPassword.clear();
    formKey.currentState?.reset();
    onSuccess();
  });

  return ChangePasswordForm(
    formKey: formKey,
    oldPassword: oldPassword,
    newPassword: newPassword,
    confirmPassword: confirmPassword,
    oldNode: useFocusNode(),
    newNode: useFocusNode(),
    confirmNode: useFocusNode(),
    viewNode: useFocusNode(),
    change: change,
  );
}

/// The form with its own button, for the profile panel, where there is no
/// title bar to hold the action. [onSuccess] says what follows a change.
HookBuilder buildChangePassword({required VoidCallback onSuccess}) {
  return HookBuilder(builder: (context) {
    final form = useChangePasswordForm(context, onSuccess: onSuccess);
    return AppForm(
      formKey: form.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          for (final field in form.buildFields(context)) ...[
            field,
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.sm),
          ButtonWidget(
            key: const Key("changePassword"),
            onClicked: () {
              FocusScope.of(context).unfocus();
              form.submit();
            },
            text: "เปลี่ยนรหัสผ่าน",
          ),
        ],
      ),
    );
  });
}

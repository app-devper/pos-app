// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:um/domain/entities/user/user.dart';

/// Admin reset of another user's password. Unlike change-password this does
/// not ask for the current one, so it is gated behind the users screen.
void showSetPasswordDialog(
  BuildContext context, {
  required User user,
  required void Function(String password) onSubmit,
}) {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController();

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text("ตั้งรหัสผ่านให้ ${user.username}"),
      // Scrolls, so the keyboard never overflows the dialog.
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: TextFormField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: appFieldDecoration(dialogContext, label: "รหัสผ่านใหม่"),
            validator: (value) {
              if (value == null || value.isEmpty) return "กรุณากรอกรหัสผ่าน";
              return FormValidators.password(value);
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text("ยกเลิก"),
        ),
        TextButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final password = controller.text;
            Navigator.of(dialogContext).pop();
            onSubmit(password);
          },
          child: const Text("บันทึก"),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

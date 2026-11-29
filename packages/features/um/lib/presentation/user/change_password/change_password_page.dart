// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/app_form.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/presentation/core/widget/build_change_password.dart';

class ChangePasswordPage extends HookWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final form = useChangePasswordForm(
      context,
      onSuccess: () => Navigator.pop(context),
    );

    return Scaffold(
      body: AppFormPage(
        title: "เปลี่ยนรหัสผ่าน",
        actionLabel: "ยืนยัน",
        onAction: form.submit,
        onBack: () => Navigator.maybePop(context),
        formKey: form.formKey,
        isDirty: () => form.isDirty,
        children: [
          AppFormSection(
            title: 'รหัสผ่าน',
            subtitle: 'รหัสผ่านใหม่ต้องมีอย่างน้อย 6 ตัวอักษร',
            children: form.buildFields(context),
          ),
        ],
      ),
    );
  }
}

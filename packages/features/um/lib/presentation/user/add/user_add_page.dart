// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/snack_bar.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/user/user.dart';
import 'package:um/hooks/use_add_user.dart';
import 'package:um/hooks/use_client_id.dart';
import 'package:um/presentation/core/widget/build_add_user.dart';

/// Adds users one after another: the form empties after each, and leaving
/// reports whether any was added so the list reloads.
class UserAddPage extends HookWidget {
  const UserAddPage({super.key});

  @override
  Widget build(BuildContext context) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final fields = useUserAddFields();
    final clientId = useClientId();
    final added = useState(false);
    final snackBar =
        CustomSnackBar(key: const Key("snackbar"), context: context);

    void success(User user) {
      snackBar.hideAll();
      snackBar.showSnackBar(text: "เพิ่ม ${user.username} สำเร็จ");
      fields.clear();
      formKey.currentState?.reset();
      added.value = true;
    }

    final add = useAddUser(context, onSuccess: success);

    return Scaffold(
      body: AppFormPage(
        title: "เพิ่มผู้ใช้",
        actionLabel: "ยืนยัน",
        onAction: () => add(fields.toParam(clientId)),
        onBack: () => Navigator.pop(context, added.value),
        formKey: formKey,
        isDirty: () => fields.isDirty,
        children: buildAddUserSections(context, fields),
      ),
    );
  }
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/error/failure.dart';
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/theme/color.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/error_state.dart';
import 'package:design_system/widgets/snack_bar.dart';
import 'package:design_system/widgets/title_bar.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/user/user.dart';
import 'package:um/hooks/use_remove_user.dart';
import 'package:um/hooks/use_update_user.dart';
import 'package:um/hooks/use_user_id.dart';
import 'package:um/presentation/core/widget/build_user.dart';

const String _title = "แก้ไขผู้ใช้";

class UserEditPage extends HookWidget {
  final String userId;

  const UserEditPage({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final reload = useState(0);
    final userInfo = useUserId(userId, [reload.value]);
    final edited = useState(false);

    void back() => Navigator.pop(context, edited.value);

    Widget loadingFrame(Widget body) => Column(
          children: [
            SafeArea(
              bottom: false,
              child: TitleBar(title: _title, onBack: back),
            ),
            const Divider(height: 1),
            Expanded(child: body),
          ],
        );

    return Scaffold(
      body: FutureBuilder<User>(
        future: userInfo,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return loadingFrame(ErrorState(
              message: toFailure(snapshot.error!).getMessage(),
              onRetry: () => reload.value++,
            ));
          }
          final user = snapshot.data;
          if (user == null) {
            return loadingFrame(
                const Center(child: CircularProgressIndicator()));
          }
          return _UserEditForm(
            user: user,
            onBack: back,
            onSaved: () => edited.value = true,
          );
        },
      ),
    );
  }
}

class _UserEditForm extends HookWidget {
  final User user;
  final VoidCallback onBack;
  final VoidCallback onSaved;

  const _UserEditForm({
    required this.user,
    required this.onBack,
    required this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    final snackBar =
        CustomSnackBar(key: const Key("snackbar"), context: context);
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final fields = useUserFormFields(user);

    String snapshot() => [
          fields.firstName,
          fields.lastName,
          fields.phone,
          fields.email,
        ].map((c) => c.text.trim()).join('\u0000');
    // What is saved, to tell edits from a form left as it was.
    final saved = useRef<String?>(null);
    saved.value ??= snapshot();

    final update = useUpdateUser(context, onSuccess: (User updated) {
      snackBar.hideAll();
      snackBar.showSnackBar(text: "บันทึก ${updated.username} สำเร็จ");
      saved.value = snapshot();
      onSaved();
    });
    final remove = useRemoveUser(context, onSuccess: (_) {
      Navigator.pop(context, true);
    });

    void confirmRemove() {
      showConfirmDialog(
        context,
        "ต้องการลบผู้ใช้งาน ${user.username} ใช่หรือไม่?",
        () => remove(user.id),
      );
    }

    return AppFormPage(
      title: _title,
      actionLabel: "บันทึก",
      onAction: () => update(fields.toParam(user.id)),
      onBack: onBack,
      formKey: formKey,
      isDirty: () => snapshot() != saved.value,
      danger: TextButton(
        onPressed: confirmRemove,
        style: TextButton.styleFrom(
          foregroundColor: CustomColor.error,
          minimumSize: const Size.fromHeight(48),
        ),
        child: const Text(
          "ลบผู้ใช้",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      children: [
        AppFormSection(
          title: 'ข้อมูลผู้ใช้',
          subtitle: 'แก้ไขชื่อและช่องทางติดต่อ',
          children: [UserFieldsColumn(fields: fields)],
        ),
      ],
    );
  }
}

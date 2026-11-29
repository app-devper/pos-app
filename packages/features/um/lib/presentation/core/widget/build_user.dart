// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/buttons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/user/param.dart';
import 'package:um/domain/entities/user/user.dart';
import 'package:um/presentation/core/widget/build_widget.dart';

/// The text controllers of a user's editable details, filled from [user].
class UserFormFields {
  final TextEditingController username;
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController phone;
  final TextEditingController email;

  const UserFormFields({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
  });

  /// The edited details, trimmed.
  UpdateUserParam toParam(String userId) => UpdateUserParam(
        userId: userId,
        userParam: UserParam(
          firstName: firstName.text.trim(),
          lastName: lastName.text.trim(),
          phone: phone.text.trim(),
          email: email.text.trim(),
        ),
      );
}

UserFormFields useUserFormFields(User user) {
  final fields = UserFormFields(
    username: useTextEditingController(),
    firstName: useTextEditingController(),
    lastName: useTextEditingController(),
    phone: useTextEditingController(),
    email: useTextEditingController(),
  );
  useEffect(() {
    fields.username.text = user.username;
    fields.firstName.text = user.firstName ?? "";
    fields.lastName.text = user.lastName ?? "";
    fields.phone.text = user.phone ?? "";
    fields.email.text = user.email ?? "";
    return null;
  }, [user]);
  return fields;
}

/// The user's fields, one per row with even gaps. Put them in a section or a
/// [Form].
class UserFieldsColumn extends HookWidget {
  final UserFormFields fields;

  const UserFieldsColumn({super.key, required this.fields});

  @override
  Widget build(BuildContext context) {
    final firstNameNode = useFocusNode();
    final lastNameNode = useFocusNode();
    final phoneNode = useFocusNode();
    final emailNode = useFocusNode();
    final viewNode = useFocusNode();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildTextFormField(
          context,
          false,
          useFocusNode(),
          fields.username,
          "ชื่อผู้ใช้",
          TextInputType.text,
          firstNameNode,
        ),
        const SizedBox(height: AppSpacing.md),
        buildTextFormField(
          context,
          true,
          firstNameNode,
          fields.firstName,
          "ชื่อ",
          TextInputType.text,
          lastNameNode,
        ),
        const SizedBox(height: AppSpacing.md),
        buildTextFormField(
          context,
          true,
          lastNameNode,
          fields.lastName,
          "นามสกุล",
          TextInputType.text,
          phoneNode,
        ),
        const SizedBox(height: AppSpacing.md),
        buildTextFormField(
          context,
          true,
          phoneNode,
          fields.phone,
          "เบอร์โทรศัพท์",
          TextInputType.phone,
          emailNode,
          validator: FormValidators.optionalPhone,
        ),
        const SizedBox(height: AppSpacing.md),
        buildTextFormField(
          context,
          true,
          emailNode,
          fields.email,
          "อีเมล",
          TextInputType.emailAddress,
          viewNode,
          validator: FormValidators.optionalEmail,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}

/// The signed-in user's own details with a save button, for the profile
/// panel, where there is no title bar to hold the action.
HookBuilder buildUser(User user, Function(UpdateUserParam) onClicked) {
  return HookBuilder(builder: (context) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final fields = useUserFormFields(user);

    return Form(
      key: formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          UserFieldsColumn(fields: fields),
          const SizedBox(height: AppSpacing.lg),
          ButtonWidget(
            key: const Key("update"),
            onClicked: () {
              FocusScope.of(context).unfocus();
              if (formKey.currentState?.validate() ?? false) {
                onClicked(fields.toParam(user.id));
              }
            },
            text: "บันทึก",
          ),
        ],
      ),
    );
  });
}

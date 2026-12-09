// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/user/param.dart';
import 'package:um/presentation/core/widget/build_widget.dart';

/// The controllers and focus order of the add-user form.
class UserAddFields {
  final TextEditingController username;
  final TextEditingController password;
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController phone;
  final TextEditingController email;

  final FocusNode usernameNode;
  final FocusNode passwordNode;
  final FocusNode firstNameNode;
  final FocusNode lastNameNode;
  final FocusNode phoneNode;
  final FocusNode emailNode;
  final FocusNode viewNode;

  const UserAddFields({
    required this.username,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.usernameNode,
    required this.passwordNode,
    required this.firstNameNode,
    required this.lastNameNode,
    required this.phoneNode,
    required this.emailNode,
    required this.viewNode,
  });

  List<TextEditingController> get _all =>
      [username, password, firstName, lastName, phone, email];

  bool get isDirty => _all.any((c) => c.text.isNotEmpty);

  void clear() {
    for (final controller in _all) {
      controller.clear();
    }
  }

  /// The new user, trimmed. The password is sent as typed.
  CreateParam toParam(String clientId) => CreateParam(
        username: username.text.trim(),
        password: password.text,
        clientId: clientId,
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        phone: phone.text.trim(),
        email: email.text.trim(),
      );
}

UserAddFields useUserAddFields() => UserAddFields(
      username: useTextEditingController(),
      password: useTextEditingController(),
      firstName: useTextEditingController(),
      lastName: useTextEditingController(),
      phone: useTextEditingController(),
      email: useTextEditingController(),
      usernameNode: useFocusNode(),
      passwordNode: useFocusNode(),
      firstNameNode: useFocusNode(),
      lastNameNode: useFocusNode(),
      phoneNode: useFocusNode(),
      emailNode: useFocusNode(),
      viewNode: useFocusNode(),
    );

/// The add-user form's sections, for [AppFormPage].
List<Widget> buildAddUserSections(BuildContext context, UserAddFields f) {
  return [
    AppFormSection(
      title: 'บัญชีผู้ใช้',
      subtitle: 'ชื่อผู้ใช้และรหัสผ่านสำหรับเข้าสู่ระบบ',
      children: [
        buildTextFormField(
          context,
          true,
          f.usernameNode,
          f.username,
          "ชื่อผู้ใช้*",
          TextInputType.text,
          f.passwordNode,
          validator: (value) => FormValidators.required(value, 'ชื่อผู้ใช้'),
        ),
        buildPasswordField(
          context,
          f.passwordNode,
          f.password,
          "รหัสผ่าน*",
          f.firstNameNode,
          validator: FormValidators.password,
        ),
      ],
    ),
    AppFormSection(
      title: 'ข้อมูลส่วนตัว',
      children: [
        buildTextFormField(
          context,
          true,
          f.firstNameNode,
          f.firstName,
          "ชื่อ",
          TextInputType.text,
          f.lastNameNode,
        ),
        buildTextFormField(
          context,
          true,
          f.lastNameNode,
          f.lastName,
          "นามสกุล",
          TextInputType.text,
          f.phoneNode,
        ),
        buildTextFormField(
          context,
          true,
          f.phoneNode,
          f.phone,
          "เบอร์โทรศัพท์",
          TextInputType.phone,
          f.emailNode,
          validator: FormValidators.optionalPhone,
        ),
        buildTextFormField(
          context,
          true,
          f.emailNode,
          f.email,
          "อีเมล",
          TextInputType.emailAddress,
          f.viewNode,
          validator: FormValidators.optionalEmail,
          textInputAction: TextInputAction.done,
        ),
      ],
    ),
  ];
}

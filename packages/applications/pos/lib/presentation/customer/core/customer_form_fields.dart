// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/param.dart';
import 'package:pos/presentation/core/readable_option.dart';

/// Digits, spaces, dashes, brackets and a plus: what a phone number is typed
/// with.
final _phoneFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9+()\- ]')),
  LengthLimitingTextInputFormatter(20),
];

/// What the customer add and edit forms hold, and how they ask for it: the
/// one place the fields, their messages and the trimmed result live.
class CustomerFormFields {
  final name = TextEditingController();
  final address = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  ItemType? type;

  CustomerFormFields({this.type});

  void dispose() {
    for (final controller in [name, address, phone, email]) {
      controller.dispose();
    }
  }

  /// The text typed into the form, trimmed, as the request.
  CustomerParam toParam() => CustomerParam(
        name: name.text.trim(),
        address: address.text.trim(),
        phone: phone.text.trim(),
        email: email.text.trim(),
        customerType: type?.type ?? '',
      );

  /// The form's titled sections; [onTypeChanged] runs after [type] is set.
  List<Widget> sections(BuildContext context, VoidCallback onTypeChanged) {
    return [
      AppFormSection(
        title: 'ข้อมูลทั่วไป',
        subtitle: 'โปรดระบุข้อมูลลูกค้า',
        children: [
          DropdownButtonFormField<ItemType>(
            isExpanded: true,
            validator: (value) =>
                value == null ? 'โปรดเลือกประเภทลูกค้า' : null,
            decoration: appFieldDecoration(
              context,
              label: 'ประเภทลูกค้า',
              hint: 'โปรดเลือกประเภทลูกค้า',
            ),
            initialValue: type,
            onChanged: (value) {
              type = value;
              onTypeChanged();
            },
            items: customerTypes
                .map((value) => readableOption(value, value.name))
                .toList(),
          ),
          TextFormField(
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            controller: name,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            decoration: appFieldDecoration(
              context,
              label: 'ชื่อลูกค้า',
              hint: 'โปรดระบุชื่อลูกค้า',
            ),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'โปรดระบุชื่อลูกค้า' : null,
          ),
          TextFormField(
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            controller: address,
            minLines: 2,
            maxLines: 2,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.next,
            textAlignVertical: TextAlignVertical.top,
            decoration: appFieldDecoration(
              context,
              label: 'ที่อยู่',
              hint: 'โปรดระบุที่อยู่',
            ),
          ),
        ],
      ),
      AppFormSection(
        title: 'การติดต่อ',
        children: [
          TextFormField(
            inputFormatters: _phoneFormatters,
            controller: phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: appFieldDecoration(
              context,
              label: 'โทรศัพท์',
              hint: 'โปรดระบุเบอร์โทรศัพท์',
            ),
            validator: FormValidators.optionalPhone,
          ),
          TextFormField(
            inputFormatters: [LengthLimitingTextInputFormatter(50)],
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            decoration: appFieldDecoration(
              context,
              label: 'อีเมล',
              hint: 'โปรดระบุอีเมล',
            ),
            validator: FormValidators.optionalEmail,
          ),
        ],
      ),
    ];
  }
}

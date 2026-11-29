// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

/// The customer a printed bill names: both parts trimmed and not blank.
typedef BillCustomerEntry = ({String name, String address});

/// Asks for the name and address to print on a bill. Answers null when the
/// user cancels; a tap outside does not close it.
Future<BillCustomerEntry?> showBillCustomerDialog(
  BuildContext context, {
  required String name,
  required String address,
}) {
  return showDialog<BillCustomerEntry>(
    barrierDismissible: false,
    context: context,
    builder: (_) => _BillCustomerDialog(name: name, address: address),
  );
}

class _BillCustomerDialog extends StatefulWidget {
  final String name;
  final String address;

  const _BillCustomerDialog({required this.name, required this.address});

  @override
  State<_BillCustomerDialog> createState() => _BillCustomerDialogState();
}

class _BillCustomerDialogState extends State<_BillCustomerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _address = TextEditingController(text: widget.address);
  final _addressNode = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _addressNode.dispose();
    super.dispose();
  }

  void _confirm() {
    submitForm(_formKey, () {
      Navigator.pop(context, (
        name: _name.text.trim(),
        address: _address.text.trim(),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ข้อมูลลูกค้า'),
      contentPadding: const EdgeInsets.all(AppSpacing.md),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: appFieldDecoration(context, label: 'ชื่อลูกค้า*'),
                validator: (v) => FormValidators.required(v, 'ชื่อลูกค้า'),
                onFieldSubmitted: (_) => _addressNode.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _address,
                focusNode: _addressNode,
                minLines: 2,
                maxLines: 2,
                keyboardType: TextInputType.multiline,
                textAlignVertical: TextAlignVertical.top,
                decoration: appFieldDecoration(context, label: 'ที่อยู่*'),
                validator: (v) => FormValidators.required(v, 'ที่อยู่'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        TextButton(onPressed: _confirm, child: const Text('ยืนยัน')),
      ],
    );
  }
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/dialogs.dart';

const double _dialogWidth = 360;
const double _dialogMinHeight = 0;
const double _dialogMaxHeight = 520;

/// What the pharmacist records for a controlled-drug sale. Every field is
/// optional; the text is trimmed before it is handed back.
typedef ComplianceSaved = void Function({
  required String patientId,
  required String prescriberName,
  required String pharmacistName,
});

/// Opens the controlled-drug form as a dialog. The body scrolls, so the
/// keyboard never overflows it.
void showComplianceDialog(
  BuildContext context, {
  String? patientId,
  String? prescriberName,
  String? pharmacistName,
  required ComplianceSaved onSaved,
}) {
  showCenterDialog(
    context: context,
    barrierDismissible: false,
    minWidth: _dialogWidth,
    maxWidth: _dialogWidth,
    minHeight: _dialogMinHeight,
    maxHeight: _dialogMaxHeight,
    builder: (_) => _ComplianceForm(
      patientId: patientId,
      prescriberName: prescriberName,
      pharmacistName: pharmacistName,
      onSaved: onSaved,
    ),
  );
}

class _ComplianceForm extends StatefulWidget {
  final String? patientId;
  final String? prescriberName;
  final String? pharmacistName;
  final ComplianceSaved onSaved;

  const _ComplianceForm({
    required this.patientId,
    required this.prescriberName,
    required this.pharmacistName,
    required this.onSaved,
  });

  @override
  State<_ComplianceForm> createState() => _ComplianceFormState();
}

class _ComplianceFormState extends State<_ComplianceForm> {
  final _formKey = GlobalKey<FormState>();
  late final _patient = TextEditingController(text: widget.patientId);
  late final _prescriber = TextEditingController(text: widget.prescriberName);
  late final _pharmacist = TextEditingController(text: widget.pharmacistName);

  @override
  void dispose() {
    _patient.dispose();
    _prescriber.dispose();
    _pharmacist.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSaved(
      patientId: _patient.text.trim(),
      prescriberName: _prescriber.text.trim(),
      pharmacistName: _pharmacist.text.trim(),
    );
    Navigator.pop(context);
  }

  Widget _field(TextEditingController controller, String label, bool last) =>
      TextFormField(
        controller: controller,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        decoration: appFieldDecoration(context, label: label),
      );

  @override
  Widget build(BuildContext context) => AppFormDialogBody(
        title: 'ข้อมูลยาควบคุม',
        actionLabel: 'บันทึก',
        onAction: _save,
        onBack: () => Navigator.pop(context),
        formKey: _formKey,
        children: [
          _field(_patient, 'ชื่อ/รหัสผู้ป่วย', false),
          _field(_prescriber, 'ชื่อแพทย์ผู้สั่งยา', false),
          _field(_pharmacist, 'ชื่อเภสัชกรผู้จ่ายยา', true),
        ],
      );
}

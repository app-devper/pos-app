// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/date_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:intl/intl.dart';

// Project imports:
import 'package:pos/presentation/core/core_widget.dart';

const _dateMaxLength = 10;
final _firstDate = DateTime(2000);
final _lastDate = DateTime(2101);

/// A required date typed as DD/MM/YYYY or chosen with the calendar button:
/// the field the forms show for their dates.
class DateFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  /// What the calendar button does, for a screen reader and on hover.
  final String pickerTooltip;
  final TextInputAction textInputAction;

  const DateFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.pickerTooltip,
    this.textInputAction = TextInputAction.next,
  });

  Future<void> _pick(BuildContext context) async {
    final typed = _parse(controller.text.trim());
    final shown = typed != null &&
        !typed.isBefore(_firstDate) &&
        !typed.isAfter(_lastDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: shown ? typed : DateTime.now(),
      firstDate: _firstDate,
      lastDate: _lastDate,
    );
    if (picked != null) {
      controller.text = DateFormat(presentDatePattern).format(picked);
    }
  }

  /// The date [text] names, or null when it is not a real day: `31/02/2030`
  /// would otherwise roll over into March.
  static DateTime? _parse(String text) {
    final date = text.tryParseDate();
    if (date == null) return null;
    return DateFormat(presentDatePattern).format(date) == text ? date : null;
  }

  /// The message for [value], or null when it is a real DD/MM/YYYY date.
  static String? validate(String? value, String label) {
    final missing = FormValidators.required(value, label);
    if (missing != null) return missing;
    final date = _parse(value!.trim());
    if (date == null) return 'รูปแบบวันที่ไม่ถูกต้อง';
    if (date.isBefore(_firstDate)) {
      return 'โปรดระบุปีตั้งแต่ ค.ศ. ${_firstDate.year}';
    }
    // A Buddhist year (2570) reads as a date 543 years away.
    return date.isAfter(_lastDate) ? 'โปรดระบุปีเป็น ค.ศ.' : null;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      inputFormatters: [
        LengthLimitingTextInputFormatter(_dateMaxLength),
        DateFormatter(),
      ],
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: textInputAction,
      decoration: appFieldDecoration(
        context,
        label: label,
        hint: 'โปรดระบุ$label',
        suffix: IconButton(
          tooltip: pickerTooltip,
          icon: const Icon(Icons.calendar_today),
          splashRadius: 20,
          color: Theme.of(context).colorScheme.primary,
          onPressed: () => _pick(context),
        ),
      ),
      validator: (value) => validate(value, label),
    );
  }
}

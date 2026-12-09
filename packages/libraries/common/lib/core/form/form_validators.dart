/// Field validators for forms. Pure Dart, Thai messages. Each returns the
/// message to show at the field, or null when the value is fine.
class FormValidators {
  FormValidators._();

  static const int minPasswordLength = 6;
  static const int _minPhoneDigits = 9;
  static const int _maxPhoneDigits = 15;

  static final RegExp _phoneShape = RegExp(r'^\+?[\d\s\-()]+$');
  static final RegExp _nonDigit = RegExp(r'\D');
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? required(String? v, String label) {
    if (v == null || v.trim().isEmpty) return 'กรุณากรอก$label';
    return null;
  }

  static String? money(
    String? v, {
    required String label,
    bool allowZero = false,
  }) {
    final missing = required(v, label);
    if (missing != null) return missing;
    final amount = double.tryParse(v!.trim());
    if (amount == null || !amount.isFinite) return '$labelต้องเป็นตัวเลข';
    if (allowZero) {
      return amount < 0 ? '$labelต้องไม่ติดลบ' : null;
    }
    return amount > 0 ? null : '$labelต้องมากกว่า 0';
  }

  /// Like [money], but blank is fine; otherwise it must be a finite number
  /// of at least 0.
  static String? optionalMoney(String? v, {required String label}) {
    if ((v ?? '').trim().isEmpty) return null;
    return money(v, label: label, allowZero: true);
  }

  static String? wholeNumber(
    String? v, {
    required String label,
    int min = 0,
    int? max,
  }) {
    final missing = required(v, label);
    if (missing != null) return missing;
    final number = int.tryParse(v!.trim());
    if (number == null) return '$labelต้องเป็นจำนวนเต็ม';
    if (number < min) return '$labelต้องไม่น้อยกว่า $min';
    if (max != null && number > max) return '$labelต้องไม่เกิน $max';
    return null;
  }

  static String? optionalPhone(String? v) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    final digitCount = text.replaceAll(_nonDigit, '').length;
    final valid = _phoneShape.hasMatch(text) &&
        digitCount >= _minPhoneDigits &&
        digitCount <= _maxPhoneDigits;
    return valid ? null : 'เบอร์โทรต้องเป็นตัวเลข 9-15 หลัก';
  }

  static String? optionalEmail(String? v) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    return _email.hasMatch(text) ? null : 'รูปแบบอีเมลไม่ถูกต้อง';
  }

  static String? password(String? v) {
    if ((v ?? '').length < minPasswordLength) {
      return 'รหัสผ่านต้องมีอย่างน้อย $minPasswordLength ตัวอักษร';
    }
    return null;
  }

  static String? matches(String? v, String other, String message) {
    return v == other ? null : message;
  }
}

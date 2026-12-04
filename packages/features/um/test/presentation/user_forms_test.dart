// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:um/presentation/user/add/user_add_page.dart';
import 'package:um/presentation/user/change_password/change_password_page.dart';
import 'package:um/presentation/user/edit/user_edit_page.dart';
import '../support/user_form_harness.dart';

const _badPhone = 'เบอร์โทรต้องเป็นตัวเลข 9-15 หลัก';
const _badEmail = 'รูปแบบอีเมลไม่ถูกต้อง';
const _shortPassword = 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';

void main() {
  late FakeUsers users;

  setUp(() async {
    users = await registerFakes();
  });

  group('user add', () {
    Future<void> open(WidgetTester tester, {double scale = 1}) async {
      await tester
          .pumpWidget(formPageApp(const UserAddPage(), textScale: scale));
      await settleForm(tester);
    }

    testWidgets('a blank username is refused at the field and nothing is sent',
        (tester) async {
      await open(tester);
      await enterField(tester, 'รหัสผ่าน*', 'secret1');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อผู้ใช้'), findsOneWidget);
      expect(users.created, isEmpty);
    });

    testWidgets('a password under 6 characters is refused', (tester) async {
      await open(tester);
      await enterField(tester, 'ชื่อผู้ใช้*', 'somsri');
      await enterField(tester, 'รหัสผ่าน*', '12345');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text(_shortPassword), findsOneWidget);
      expect(users.created, isEmpty);
    });

    testWidgets('the password is obscured and can be shown', (tester) async {
      await open(tester);
      TextField field() => tester.widget<TextField>(formField('รหัสผ่าน*'));
      expect(field().obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      expect(field().obscureText, isFalse);
      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });

    testWidgets('a bad phone or email is refused', (tester) async {
      await open(tester);
      await enterField(tester, 'ชื่อผู้ใช้*', 'somsri');
      await enterField(tester, 'รหัสผ่าน*', 'secret1');
      await enterField(tester, 'เบอร์โทรศัพท์', '12');
      await enterField(tester, 'อีเมล', 'not-an-email');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text(_badPhone), findsOneWidget);
      expect(find.text(_badEmail), findsOneWidget);
      expect(users.created, isEmpty);
    });

    testWidgets('a valid form is sent trimmed', (tester) async {
      await open(tester);
      await enterField(tester, 'ชื่อผู้ใช้*', '  somsri ');
      await enterField(tester, 'รหัสผ่าน*', 'secret1');
      await enterField(tester, 'เบอร์โทรศัพท์', '081-234-5678');
      await tapFormAction(tester, 'ยืนยัน');

      expect(users.created, hasLength(1));
      expect(users.created.single.username, 'somsri');
      expect(users.created.single.clientId, 'client-1');
    });

    testWidgets('fits a phone with the keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await open(tester, scale: 1.3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      useViewport(tester, const Size(1400, 900));
      await open(tester);
      expect(tester.getSize(formField('ชื่อผู้ใช้*')).width,
          lessThanOrEqualTo(640));
      expect(find.text('เพิ่มผู้ใช้'), findsWidgets);
    });
  });

  group('user edit', () {
    Future<void> open(WidgetTester tester, {double scale = 1}) async {
      await tester.pumpWidget(
          formPageApp(const UserEditPage(userId: 'u1'), textScale: scale));
      await settleForm(tester);
    }

    testWidgets('a bad phone or email is refused and nothing is sent',
        (tester) async {
      await open(tester);
      await enterField(tester, 'เบอร์โทรศัพท์', '12');
      await enterField(tester, 'อีเมล', 'nope');
      await tapFormAction(tester, 'บันทึก');

      expect(find.text(_badPhone), findsOneWidget);
      expect(find.text(_badEmail), findsOneWidget);
      expect(users.updated, isEmpty);
    });

    testWidgets('a valid form is sent', (tester) async {
      await open(tester);
      await enterField(tester, 'ชื่อ', ' สมหญิง ');
      await tapFormAction(tester, 'บันทึก');

      expect(users.updated.single.userParam.firstName, 'สมหญิง');
    });

    testWidgets('delete is a red text button at the end', (tester) async {
      await open(tester);
      final delete = find.widgetWithText(TextButton, 'ลบผู้ใช้');
      await tester.ensureVisible(delete);
      expect(delete, findsOneWidget);
      expect(find.byIcon(Icons.delete), findsNothing);
    });

    testWidgets('a load error shows a retry that reloads', (tester) async {
      users.failLoad = true;
      await open(tester);
      expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsOneWidget);
      expect(formField('ชื่อ'), findsNothing);

      users.failLoad = false;
      await tester.tap(find.text('ลองใหม่'));
      await settleForm(tester);

      expect(find.text('โหลดข้อมูลไม่สำเร็จ'), findsNothing);
      expect(formField('ชื่อ'), findsOneWidget);
      expect(users.loads, 2);
    });

    testWidgets('fits a phone with the keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await open(tester, scale: 1.3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      useViewport(tester, const Size(1400, 900));
      await open(tester);
      expect(tester.getSize(formField('ชื่อ')).width, lessThanOrEqualTo(640));
    });
  });

  group('change password', () {
    Future<void> open(WidgetTester tester, {double scale = 1}) async {
      await tester.pumpWidget(
          formPageApp(const ChangePasswordPage(), textScale: scale));
      await settleForm(tester);
    }

    testWidgets('typing in one field shows no error under the others',
        (tester) async {
      await open(tester);
      await enterField(tester, 'รหัสผ่านเดิม*', 'oldpass1');

      expect(find.textContaining('กรุณากรอก'), findsNothing);
      expect(find.text('รหัสผ่านใหม่ไม่ตรงกัน'), findsNothing);
    });

    testWidgets('blank fields are errors at the fields, not a snackbar',
        (tester) async {
      await open(tester);
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกรหัสผ่านเดิม'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(users.passwordChanges, isEmpty);
    });

    testWidgets('a mismatch is an error at the confirm field', (tester) async {
      await open(tester);
      await enterField(tester, 'รหัสผ่านเดิม*', 'oldpass1');
      await enterField(tester, 'รหัสผ่านใหม่*', 'newpass1');
      await enterField(tester, 'ยืนยันรหัสผ่านใหม่*', 'newpass2');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('รหัสผ่านใหม่ไม่ตรงกัน'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(users.passwordChanges, isEmpty);
    });

    testWidgets('a short new password is refused', (tester) async {
      await open(tester);
      await enterField(tester, 'รหัสผ่านเดิม*', 'oldpass1');
      await enterField(tester, 'รหัสผ่านใหม่*', '123');
      await enterField(tester, 'ยืนยันรหัสผ่านใหม่*', '123');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text(_shortPassword), findsOneWidget);
      expect(users.passwordChanges, isEmpty);
    });

    testWidgets('a valid form is sent', (tester) async {
      await open(tester);
      await enterField(tester, 'รหัสผ่านเดิม*', 'oldpass1');
      await enterField(tester, 'รหัสผ่านใหม่*', 'newpass1');
      await enterField(tester, 'ยืนยันรหัสผ่านใหม่*', 'newpass1');
      await tapFormAction(tester, 'ยืนยัน');

      expect(users.passwordChanges.single.newPassword, 'newpass1');
    });

    testWidgets('fits a phone with the keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await open(tester, scale: 1.3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      useViewport(tester, const Size(1400, 900));
      await open(tester);
      expect(tester.getSize(formField('รหัสผ่านเดิม*')).width,
          lessThanOrEqualTo(640));
    });
  });
}

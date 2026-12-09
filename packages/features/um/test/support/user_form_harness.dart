// What the user form tests share: fake repositories, the app shell with the
// real theme, field lookup by label and the viewports.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:design_system/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:um/container.dart';
import 'package:um/domain/entities/auth/user_session.dart';
import 'package:um/domain/entities/user/param.dart';
import 'package:um/domain/entities/user/user.dart';
import 'package:um/domain/repositories/login_repository.dart';
import 'package:um/domain/repositories/user_repository.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';
import 'package:um/domain/usecase/user_use_cases.dart';

User sampleUser() => User(
      id: 'u1',
      username: 'somchai',
      firstName: 'สมชาย',
      lastName: 'ใจดี',
      role: 'ADMIN',
      status: 'ACTIVE',
      createdBy: '',
      createdDate: '',
      updatedBy: '',
      updatedDate: '',
    );

class FakeUsers implements UserRepository {
  final List<CreateParam> created = [];
  final List<UpdateUserParam> updated = [];
  final List<ChangePasswordParam> passwordChanges = [];
  final List<String> removed = [];
  int loads = 0;
  bool failLoad = false;

  @override
  Future<User> createUser(CreateParam param) async {
    created.add(param);
    return sampleUser();
  }

  @override
  Future<User> getUserById(String userId) async {
    loads++;
    if (failLoad) throw Exception('offline');
    return sampleUser();
  }

  @override
  Future<User> updateUserById(UpdateUserParam param) async {
    updated.add(param);
    return sampleUser();
  }

  @override
  Future<User> removeUserById(String userId) async {
    removed.add(userId);
    return sampleUser();
  }

  @override
  Future<bool> changePassword(ChangePasswordParam param) async {
    passwordChanges.add(param);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Login implements LoginRepository {
  @override
  String getClientId() => 'client-1';

  @override
  Future<List<UserSession>> getSessions() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<FakeUsers> registerFakes() async {
  await sl.reset();
  final users = FakeUsers();
  final login = _Login();
  sl.registerFactory(() => CreateUserUseCase(users));
  sl.registerFactory(() => GetUserUseCase(users));
  sl.registerFactory(() => UpdateUserUseCase(users));
  sl.registerFactory(() => RemoveUserUseCase(users));
  sl.registerFactory(() => ChangePasswordUseCase(users));
  sl.registerFactory(() => GetClientIdUseCase(login));
  return users;
}

Widget formPageApp(Widget page, {double textScale = 1}) => MaterialApp(
      theme: CustomTheme.mainTheme,
      localizationsDelegates: [CommonLocalizationsDelegate()],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: page,
    );

Future<void> settleForm(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5));

Finder formField(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

Future<void> enterField(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(formField(label));
  await tester.pump();
  await tester.enterText(formField(label), text);
  await tester.pump();
}

Future<void> tapFormAction(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(TextButton, label));
  await settleForm(tester);
}

void useViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void useKeyboardPhone(WidgetTester tester) {
  useViewport(tester, const Size(360, 640));
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  addTearDown(tester.view.resetViewInsets);
}

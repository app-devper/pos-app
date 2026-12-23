// The user's rule: every input and dropdown is the same colour. Five forms
// from different screens are pumped, and each text field and dropdown must
// draw the theme's one fill, in the light and in the dark theme.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/localizations/localizations_delegate.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/repositories/receive_repository.dart';
import 'package:pos/domain/repositories/supplier_repository.dart';
import 'package:pos/presentation/customer/add/customer_add_page.dart';
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';
import 'package:pos/presentation/product/edit/product_edit_page.dart';
import 'package:pos/presentation/product/edit/product_edit_view_model.dart';
import 'package:pos/presentation/receive/manage/receive_manage_page.dart';
import 'package:pos/presentation/receive/manage/receive_manage_view_model.dart';
import 'package:pos/presentation/supplier/add/supplier_add_page.dart';
import 'package:pos/presentation/supplier/add/supplier_add_view_model.dart';
import 'package:um/domain/entities/auth/user_session.dart';
import 'package:um/domain/repositories/login_repository.dart';
import 'package:um/domain/repositories/user_repository.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';
import 'package:um/domain/usecase/user_use_cases.dart';
import 'package:um/presentation/user/add/user_add_page.dart';
import '../../support/app_languages.dart';
import '../product/forms/product_forms_test.dart' as products;
import '../product/product_navigation_test.dart' as nav;
import '../receive/manage/receive_manage_view_model_test.dart' as receipts;
import 'customer_forms_test.dart' as customers;
import 'supplier_forms_test.dart' as suppliers;

class _Users implements UserRepository {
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

typedef _Form = ({String name, Widget Function() page, bool dropdown});

final _forms = <_Form>[
  (
    name: 'product edit',
    dropdown: true,
    page: () => ProductEditPage(
          product: nav.paracetamol(),
          onBack: () {},
          onEdit: () {},
          onRemove: () {},
        ),
  ),
  (
    name: 'customer add',
    dropdown: true,
    page: () => CustomerAddPage(onBack: () {}, onAdd: (_) {}),
  ),
  (
    name: 'supplier add',
    dropdown: false,
    page: () => const SupplierAddPage(),
  ),
  (
    name: 'receive manage',
    dropdown: false,
    page: () => const ReceiveManagePage(receiveId: null),
  ),
  (name: 'user add', dropdown: false, page: () => const UserAddPage()),
];

Future<void> _register() async {
  await sl.reset();
  final users = _Users();
  final login = _Login();
  sl.registerFactory(
      () => ProductEditViewModel(productRepo: products.RecordingProducts()));
  sl.registerFactory(
      () => CustomerAddViewModel(customerRepo: customers.RecordingCustomers()));
  sl.registerFactory(
      () => SupplierAddViewModel(supplierRepo: suppliers.RecordingSuppliers()));
  final SupplierRepository supplierRepo = receipts.FakeSupplierRepository();
  final ReceiveRepository receiveRepo = receipts.FakeReceiveRepository();
  sl.registerFactory(() => ReceiveManageViewModel(
        receiveRepo: receiveRepo,
        supplierRepo: supplierRepo,
        productRepo: receipts.FakeProductRepository(),
      ));
  sl.registerFactory(() => CreateUserUseCase(users));
  sl.registerFactory(() => GetClientIdUseCase(login));
}

void main() {
  tearDown(() async => sl.reset());

  for (final dark in [false, true]) {
    final colors = dark ? AppColors.dark : AppColors.light;
    for (final form in _forms) {
      testWidgets(
          '${form.name}: every field and dropdown has one fill (dark=$dark)',
          (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _register();

        await tester.pumpWidget(MaterialApp(
          theme: dark ? CustomTheme.darkTheme : CustomTheme.mainTheme,
          localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
          home: Scaffold(body: form.page()),
        ));
        await tester.pumpAndSettle(const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));

        final fills = tester
            .widgetList<InputDecorator>(find.byType(InputDecorator))
            .map((d) => d.decoration
                .applyDefaults(Theme.of(tester.element(find.byWidget(d)))
                    .inputDecorationTheme)
                .fillColor)
            .toList();
        expect(fills.length, greaterThanOrEqualTo(2), reason: form.name);
        expect(find.byType(TextField), findsWidgets, reason: form.name);
        if (form.dropdown) {
          expect(
              find.byWidgetPredicate((w) => w is DropdownButtonFormField),
              findsWidgets,
              reason: '${form.name} has a dropdown');
        }
        expect(fills.every((c) => c == colors.surfaceSunken), isTrue,
            reason: '${form.name}: $fills');
      });
    }
  }
}

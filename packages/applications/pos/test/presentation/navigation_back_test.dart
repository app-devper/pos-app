// System Back (Android's button, the browser's Back on the web) inside the
// app: an inner page returns to the page it was opened from, and only the
// selling screen leaves the app.

// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/config/app_config.dart';
import 'package:common/localizations/localizations_delegate.dart';
import 'package:design_system/theme/theme.dart';
import 'package:design_system/widgets/app_shell_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:um/domain/entities/auth/login.dart';
import 'package:um/domain/entities/auth/system.dart';
import 'package:um/domain/usecase/auth_use_cases.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';
import 'package:pos/presentation/customer/main/customer_view_model.dart';
import 'package:pos/presentation/customer/main/customers_view_model.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/home/main/home_page.dart';
import 'package:pos/presentation/home/main/pos_shell.dart';
import 'package:pos/presentation/home/main/inner_page_frame.dart';
import 'package:pos/domain/model/order/order_detail.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/presentation/home/main/home_view_model.dart';
import 'package:pos/presentation/order/detail/order_detail_view_model.dart';
import 'package:pos/presentation/order/main/order_view_model.dart';
import 'package:pos/presentation/product/edit/product_edit_view_model.dart';
import 'package:pos/presentation/product/main/product_view_model.dart';
import 'package:pos/presentation/product/main/products_view_model.dart';
import 'package:pos/presentation/stock_count/main/stock_counts_view_model.dart';
import 'package:pos/presentation/receive/main/receives_view_model.dart';
import 'package:pos/presentation/router.dart';
import 'package:pos/presentation/category/main/category_view_model.dart';
import 'package:pos/presentation/product/expired/products_expired_view_model.dart';
import 'package:pos/presentation/supplier/main/suppliers_view_model.dart';
import '../support/app_fonts.dart';
import '../support/app_languages.dart';
import 'customer/main/customer_page_test.dart' as customers;
import 'home/main/cart_page_sale_test.dart' as cart;
import 'home/main/home_view_model_test.dart' as home;
import 'order/detail/order_detail_view_model_test.dart' as bill;
import 'order/main/order_view_model_test.dart' as bills;
import 'product/product_navigation_test.dart' as products;
import 'stock_count/manage/stock_count_manage_view_model_test.dart' as counts;
import 'supplier/info/supplier_info_view_model_test.dart' as shop;
import 'receive/main/receives_view_model_test.dart' as receipts;
import 'category/main/category_view_model_test.dart' as categories;
import 'product/expired/products_expired_view_model_test.dart' as expiring;
import 'supplier/main/suppliers_view_model_test.dart' as suppliers;

/// The จัดการ landing page, recognised by a tile only it shows.
final _managePage = find.text('จัดการลูกค้า');

void _registerApp({String role = 'ADMIN'}) {
  cart.registerSellingScreen('OD_202611260001');
  final login = home.FakeLoginRepository(role: role);
  sl.registerFactory(() => HomeViewModel(
        getRoleUseCase: GetRoleUseCase(login),
        logoutUseCase: LogoutUseCase(login),
      ));
  sl.registerFactory(() => ReceivesViewModel(
      receiveRepo: receipts.FakeReceiveRepository(
          receives: [receipts.buildReceive('1', 'RC-1')])));
  _registerProducts();
  _registerBills(login);
  sl.registerFactory(() =>
      StockCountsViewModel(stockCountRepo: counts.FakeStockCountRepository()));
  sl.registerFactory(() => shop.buildViewModel(shop.FakeSupplierRepository()));
  final people = customers.ServerCustomers();
  sl.registerFactory(() => CustomersViewModel(customerRepo: people));
  sl.registerFactory(() => CustomerViewModel(customerRepo: people));
  sl.registerFactory(() => CustomerAddViewModel(customerRepo: people));
  sl.registerFactory(() => SuppliersViewModel(
      supplierRepo: suppliers.FakeSupplierRepository(
          suppliers: [suppliers.buildSupplier('1')])));
  sl.registerFactory(() => CategoryViewModel(
      categoryRepo: categories.FakeCategoryRepository(
          categories: [categories.buildCategory('1')])));
  sl.registerFactory<ProductsExpiredViewModel>(() =>
      expiring.buildViewModel(expiring.FakeProductRepository()));
}

void _registerProducts() {
  final catalogue = products.Catalogue([products.paracetamol()]);
  sl.registerFactory(() => ProductViewModel(productRepo: catalogue));
  sl.registerFactory(() => ProductsViewModel(productRepo: catalogue));
  sl.registerFactory(() => ProductEditViewModel(productRepo: catalogue));
}

/// One bill, OD-1, listed and opened as the detail of bill OD_DETAIL.
void _registerBills(home.FakeLoginRepository login) {
  sl.registerFactory(() => OrderViewModel(
        orderRepo:
            bills.FakeOrderRepository(orders: [bills.order('1', 'Cash')]),
        getRoleUseCase: GetRoleUseCase(login),
      ));
  sl.registerFactory(() => OrderDetailViewModel(
        getRoleUseCase: GetRoleUseCase(login),
        orderRepo: bill.FakeOrderRepository(
            orderDetail: OrderDetail(
          id: '1',
          createdDate: '2026-11-26T10:00:00Z',
          items: const [],
          total: 100,
          totalCost: 40,
          discount: 0,
          type: 'Cash',
          code: 'OD_DETAIL',
          customerCode: '',
          customerName: '',
        )),
        supplierRepo: bill.FakeSupplierRepository(
            supplier: Supplier(
                id: 's1', name: 'ร้าน', address: '', phone: '', taxId: '')),
        customerRepo: bill.FakeCustomerRepository(),
        productRepo: products.Catalogue(const []),
      ));
}

/// A session whose role comes back when [role] completes.
class _PendingRole extends home.FakeLoginRepository {
  final Future<String> pendingRole;

  _PendingRole(this.pendingRole);

  @override
  Future<String> getRole() => pendingRole;
}

/// A stored session that is still alive, for the POS system.
class _LiveSession extends home.FakeLoginRepository {
  _LiveSession({super.role = 'ADMIN'});

  @override
  Future<Login> keepAlive() async => Login(accessToken: 'token');

  @override
  Future<System> getSystem() async => System(
      id: 's', clientId: 'c', systemName: 'POS', systemCode: 'POS', host: '');
}

/// The app reloaded in the browser at [address], with a live session of
/// [role]: the splash page checks the session first, as at every start.
Future<void> _reloadAt(WidgetTester tester, String address,
    {String role = 'ADMIN'}) async {
  useViewSize(tester, phoneSize);
  _registerApp(role: role);
  sl.registerLazySingleton(() => AppConfig(
      apiUrl: '', logo: '', name: 'POS', system: 'POS', home: homeRoute));
  sl.registerFactory(() => RestoreSessionUseCase(_LiveSession(role: role)));
  await tester.pumpWidget(MaterialApp(
    theme: CustomTheme.mainTheme,
    localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
    onGenerateRoute: RouterApp.generateRoute,
    onGenerateInitialRoutes: RouterApp.generateInitialRoutes,
    initialRoute: address,
  ));
  await _settle(tester);
}

/// Lets loads and route transitions run without waiting on spinners, which
/// never settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The app as the router builds it, signed in as [role] (an admin), on
/// the selling screen, or on home's [section].
Future<void> _openApp(WidgetTester tester,
    {Size size = phoneSize, String role = 'ADMIN', String? section}) async {
  useViewSize(tester, size);
  _registerApp(role: role);
  await tester.pumpWidget(MaterialApp(
    theme: CustomTheme.mainTheme,
    localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
    onGenerateRoute: RouterApp.generateRoute,
    home: HomePage(section: section),
  ));
  await _settle(tester);
}

/// Opens the shell section [label] from its tab (the bottom bar on a
/// phone).
Future<void> _openSection(WidgetTester tester, String label) async {
  await tester.tap(_tab(label));
  await _settle(tester);
}

/// The shell's tab [label], drawn and reachable.
Finder _tab(String label) => find
    .byWidgetPredicate((w) => w is AppShellTab && w.label == label)
    .hitTestable();

/// The account button of the shell.
final _accountButton = find.byTooltip(AppShellAccountButton.tooltip);

/// The selling screen, recognised by its cart's title.
final _sellingScreen = find.text('ตะกร้าสินค้า #1');

/// The addresses the app reports to the browser, in order.
List<String> _watchAddress(WidgetTester tester) {
  final addresses = <String>[];
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.navigation, (call) async {
    if (call.method == 'routeInformationUpdated') {
      final args = call.arguments as Map<Object?, Object?>;
      addresses.add('${args['uri'] ?? args['location']}');
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.navigation, null));
  return addresses;
}

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _settle(tester);
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(() async => sl.reset());

  testWidgets('system Back on the receipts list returns to จัดการ',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('ใบรับสินค้า'));
    await _settle(tester);
    expect(find.text('RC-1').hitTestable(), findsOneWidget);

    // Act
    await _systemBack(tester);

    // Assert
    expect(_managePage.hitTestable(), findsOneWidget);
    expect(find.text('RC-1'), findsNothing);
  });

  testWidgets('system Back on the customer list returns to จัดการ',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('จัดการลูกค้า'));
    await _settle(tester);
    expect(find.text('ลูกค้าเดิม').hitTestable(), findsOneWidget);

    // Act
    await _systemBack(tester);

    // Assert
    expect(_managePage.hitTestable(), findsOneWidget);
    expect(find.text('ลูกค้าเดิม'), findsNothing);
  });

  // These lists had routes but no way in: nothing in the app opened them.
  for (final (card, shown) in [
    ('ร้านขายสินค้า', 'name-1'),
    ('ประเภทสินค้า', 'name-1'),
    ('สินค้าหมดอายุ', 'ใกล้หมดอายุ180วัน'),
  ]) {
    testWidgets('จัดการ opens $card, and system Back returns to จัดการ',
        (tester) async {
      // Arrange
      await _openApp(tester);
      await _openSection(tester, 'จัดการ');

      // Act
      await tester.tap(find.text(card));
      await _settle(tester);

      // Assert: a จัดการ list, framed like the others (tabs kept above it
      // on a wide screen).
      expect(find.text(shown).hitTestable(), findsOneWidget);
      expect(
          find.ancestor(
              of: find.text(shown), matching: find.byType(InnerPageFrame)),
          findsOneWidget);

      // Act
      await _systemBack(tester);

      // Assert
      expect(_managePage.hitTestable(), findsOneWidget);
      expect(find.text(shown), findsNothing);
    });
  }

  testWidgets('system Back on จัดการ goes to the selling screen',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');

    // Act
    final handled = await tester.binding.handlePopRoute();
    await _settle(tester);

    // Assert
    expect(handled, isTrue);
    expect(_sellingScreen.hitTestable(), findsOneWidget);
  });

  testWidgets('system Back on the selling screen leaves the app',
      (tester) async {
    // Arrange
    await _openApp(tester);

    // Act
    final handled = await tester.binding.handlePopRoute();

    // Assert
    expect(handled, isFalse);
  });

  testWidgets('system Back with the account menu open closes only the menu',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(_accountButton.hitTestable());
    await _settle(tester);
    expect(find.text(PosShell.logoutLabel).hitTestable(), findsOneWidget);

    // Act
    await _systemBack(tester);

    // Assert
    expect(find.text(PosShell.logoutLabel), findsNothing);
    expect(_managePage.hitTestable(), findsOneWidget);
  });

  testWidgets('system Back with a dialog open closes only the dialog',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('ใบรับสินค้า'));
    await _settle(tester);
    await tester.tap(find.byTooltip('คำสั่งเพิ่มเติม'));
    await _settle(tester);
    expect(find.text('เพิ่มใบรับสินค้า').hitTestable(), findsOneWidget);

    // Act
    await _systemBack(tester);

    // Assert
    expect(find.text('เพิ่มใบรับสินค้า'), findsNothing);
    expect(find.text('RC-1').hitTestable(), findsOneWidget);
  });

  testWidgets('system Back on the stock counts list returns to จัดการ',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('นับสต็อก'));
    await _settle(tester);
    expect(_managePage.hitTestable(), findsNothing);

    // Act
    await _systemBack(tester);

    // Assert
    expect(_managePage.hitTestable(), findsOneWidget);
  });

  testWidgets('system Back on a bill detail returns to the bills list',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'รายการขาย');
    await tester.tap(find.text('OD-1'));
    await _settle(tester);
    expect(find.textContaining('OD_DETAIL').hitTestable(), findsWidgets);

    // Act
    await _systemBack(tester);

    // Assert
    expect(find.textContaining('OD_DETAIL'), findsNothing);
    expect(find.text('OD-1').hitTestable(), findsOneWidget);
  });

  for (final size in [phoneSize, desktopSize]) {
    testWidgets('system Back on a product detail returns to the list at $size',
        (tester) async {
      // Arrange
      await _openApp(tester, size: size);
      await _openSection(tester, 'สินค้า');
      await tester.tap(find.text('Paracetamol').hitTestable().first);
      await _settle(tester);
      expect(find.text('ข้อมูลทั่วไป').hitTestable(), findsWidgets);

      // Act
      await _systemBack(tester);

      // Assert
      expect(find.text('ข้อมูลทั่วไป'), findsNothing);
      expect(_sellingScreen, findsNothing);
      expect(find.text('Paracetamol').hitTestable(), findsOneWidget);
    });
  }

  testWidgets(
      'choosing สินค้า again on a product detail keeps Back to the list',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'สินค้า');
    await tester.tap(find.text('Paracetamol').hitTestable().first);
    await _settle(tester);
    await _openSection(tester, 'สินค้า');
    expect(find.text('ข้อมูลทั่วไป').hitTestable(), findsWidgets);

    // Act
    await _systemBack(tester);

    // Assert
    expect(_sellingScreen, findsNothing);
    expect(find.text('Paracetamol').hitTestable(), findsOneWidget);
  });

  testWidgets('system Back on the add-customer form returns to the list',
      (tester) async {
    // Arrange
    await _openApp(tester);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('จัดการลูกค้า'));
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.add).hitTestable());
    await _settle(tester);
    expect(find.text('ลูกค้าเดิม').hitTestable(), findsNothing);

    // Act
    await _systemBack(tester);

    // Assert
    expect(find.text('ลูกค้าเดิม').hitTestable(), findsOneWidget);
  });

  for (final (tile, title) in [
    ('ใบรับสินค้า', 'รายการรับสินค้า'),
    ('นับสต็อก', 'นับสต็อก'),
    ('จัดการลูกค้า', 'ข้อมูลลูกค้า'),
  ]) {
    for (final size in [phoneSize, desktopSize]) {
      testWidgets(
          '$tile starts its header with a back arrow named ย้อนกลับ, '
          'not the menu, at $size', (tester) async {
        // Arrange
        await _openApp(tester, size: size);
        await _openSection(tester, 'จัดการ');
        await tester.tap(find.text(tile));
        await _settle(tester);
        final arrow = find.byTooltip('ย้อนกลับ').hitTestable();

        // Assert
        expect(arrow, findsOneWidget);
        expect(find.byTooltip('เมนู').hitTestable(), findsNothing);
        expect(find.byIcon(Icons.arrow_back).hitTestable(), findsOneWidget);
        final heading = find.text(title).hitTestable().last;
        expect(tester.getCenter(arrow).dx,
            lessThan(tester.getTopLeft(heading).dx));

        // Act
        await tester.tap(arrow);
        await _settle(tester);

        // Assert
        expect(_managePage.hitTestable(), findsOneWidget);
      });
    }
  }

  testWidgets(
      'on a wide screen the side menu stays beside a page opened from '
      'จัดการ and still leads to every section', (tester) async {
    // Arrange
    await _openApp(tester, size: desktopSize);
    await _openSection(tester, 'จัดการ');
    await tester.tap(find.text('ใบรับสินค้า'));
    await _settle(tester);
    expect(find.text('RC-1').hitTestable(), findsOneWidget);

    // Act
    await _openSection(tester, 'ขายสินค้า');

    // Assert
    expect(_sellingScreen.hitTestable(), findsOneWidget);
    expect(find.text('RC-1'), findsNothing);
  });

  for (final (section, tile, command) in [
    ('สินค้า', null, 'ส่งออกสินค้า'),
    ('จัดการ', 'ใบรับสินค้า', 'เพิ่มใบรับสินค้า'),
  ]) {
    testWidgets(
        'the ${tile ?? section} list on a phone shows one menu at most: '
        'its commands sit behind คำสั่งเพิ่มเติม', (tester) async {
      // Arrange
      await _openApp(tester);
      await _openSection(tester, section);
      if (tile != null) {
        await tester.tap(find.text(tile));
        await _settle(tester);
      }

      expect(find.byIcon(Icons.menu).evaluate().length, lessThanOrEqualTo(1));
      expect(find.byIcon(Icons.more_vert).hitTestable(), findsOneWidget);

      // Act
      await tester.tap(find.byTooltip('คำสั่งเพิ่มเติม').hitTestable());
      await _settle(tester);

      // Assert
      expect(find.text(command).hitTestable(), findsOneWidget);
    });
  }

  for (final (tile, address) in [
    ('ใบรับสินค้า', '/receives'),
    ('จัดการลูกค้า', '/customers'),
    ('นับสต็อก', '/stock-counts'),
    ('ร้านค้าของฉัน', '/supplier'),
  ]) {
    testWidgets('$tile puts $address in the address bar, and Back takes it off',
        (tester) async {
      // Arrange
      final addresses = _watchAddress(tester);
      await _openApp(tester);
      await _openSection(tester, 'จัดการ');

      // Act
      await tester.tap(find.text(tile));
      await _settle(tester);
      final opened = addresses.isEmpty ? null : addresses.last;
      await _systemBack(tester);

      // Assert
      expect(opened, address);
      expect(addresses.last, isNot(address));
    });
  }

  // A reload or a typed address starts at the splash, which checks the
  // session, and ends on selling, whatever the address and the role: a page
  // that needs what the page before handed it cannot be rebuilt, and an
  // admin page must not open for another role.
  for (final role in ['ADMIN', 'USER']) {
    for (final address in [orderDetailRoute, productEditRoute, receivesRoute]) {
      testWidgets('a start at $address as $role ends on the selling screen',
          (tester) async {
        // Arrange / Act
        await _reloadAt(tester, address, role: role);

        // Assert
        expect(tester.takeException(), isNull);
        expect(_sellingScreen.hitTestable(), findsOneWidget);
        expect(find.text('RC-1'), findsNothing);
        expect(_managePage, findsNothing);
      });
    }
  }

  testWidgets(
      'on a wide screen a form opened from จัดการ shows no side menu, '
      'only its back arrow', (tester) async {
    // Arrange
    await _openApp(tester, size: desktopSize);
    await _openSection(tester, 'จัดการ');

    // Act
    await tester.tap(find.text('ร้านค้าของฉัน'));
    await _settle(tester);

    // Assert
    expect(_managePage.hitTestable(), findsNothing);
    expect(find.byTooltip('ย้อนกลับ').hitTestable(), findsOneWidget);
    expect(_tab('ขายสินค้า'), findsNothing);
  });

  testWidgets(
      'on a wide screen a list opened from จัดการ has the shell\'s side '
      'menu, with its user info and sign-out', (tester) async {
    // Arrange
    await _openApp(tester, size: desktopSize);
    await _openSection(tester, 'จัดการ');

    // Act
    await tester.tap(find.text('ใบรับสินค้า'));
    await _settle(tester);

    // Assert
    expect(find.text('RC-1').hitTestable(), findsOneWidget);
    expect(_tab('จัดการ'), findsOneWidget);
    final userInfo =
        Languages.of(tester.element(find.text('RC-1'))).userInfoTitle;
    await tester.tap(_accountButton.hitTestable());
    await _settle(tester);
    expect(find.text(PosShell.logoutLabel).hitTestable(), findsOneWidget);
    expect(find.text(userInfo).hitTestable(), findsOneWidget);
  });

  testWidgets(
      'a list from จัดการ waits for the role on a page showing progress',
      (tester) async {
    // Arrange
    useViewSize(tester, desktopSize);
    _registerApp();
    final role = Completer<String>();
    sl.unregister<HomeViewModel>();
    final login = _PendingRole(role.future);
    sl.registerFactory(() => HomeViewModel(
          getRoleUseCase: GetRoleUseCase(login),
          logoutUseCase: LogoutUseCase(login),
        ));

    // Act
    await tester.pumpWidget(MaterialApp(
      theme: CustomTheme.mainTheme,
      localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
      onGenerateRoute: RouterApp.generateRoute,
      home: const InnerPageFrame(child: Scaffold(body: Text('page'))),
    ));
    await _settle(tester);

    // Assert: not yet built, a page of progress instead (no admin menu)
    expect(find.text('page'), findsNothing);
    expect(
        find.descendant(
            of: find.byType(Scaffold),
            matching: find.byType(CircularProgressIndicator)),
        findsOneWidget);
    expect(find.text('ขายสินค้า'), findsNothing);

    // Act
    role.complete('ADMIN');
    await _settle(tester);

    // Assert
    expect(find.text('page').hitTestable(), findsOneWidget);
    expect(find.text('ขายสินค้า').hitTestable(), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a non-admin who lands on a list from จัดการ is sent home',
      (tester) async {
    // Arrange
    useViewSize(tester, desktopSize);
    _registerApp(role: 'USER');

    // Act
    await tester.pumpWidget(MaterialApp(
      theme: CustomTheme.mainTheme,
      localizationsDelegates: [CommonLocalizationsDelegate(), thaiLanguages],
      onGenerateRoute: RouterApp.generateRoute,
      home: const InnerPageFrame(child: Scaffold(body: Text('page'))),
    ));
    await _settle(tester);

    // Assert
    expect(find.text('page'), findsNothing);
    expect(_sellingScreen.hitTestable(), findsOneWidget);
    expect(find.text('จัดการ').hitTestable(), findsNothing);
  });

  testWidgets('home asked for จัดการ by a non-admin opens selling instead',
      (tester) async {
    // Arrange / Act
    await _openApp(tester, role: 'USER', section: 'database');

    // Assert
    expect(_managePage, findsNothing);
    expect(_sellingScreen.hitTestable(), findsOneWidget);
  });

  testWidgets('home asked for จัดการ by an admin opens จัดการ', (tester) async {
    // Arrange / Act
    await _openApp(tester, section: 'database');

    // Assert
    expect(_managePage.hitTestable(), findsOneWidget);
  });

  testWidgets('a start at the splash address ends on the selling screen',
      (tester) async {
    // Arrange / Act
    await _reloadAt(tester, '/um-splash');

    // Assert
    expect(_sellingScreen.hitTestable(), findsOneWidget);
  });
}

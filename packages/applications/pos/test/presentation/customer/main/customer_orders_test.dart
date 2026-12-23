import 'package:common/core/error/exception.dart';
import 'package:design_system/widgets/error_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/order/order_summary.dart';
import 'package:pos/domain/repositories/order_repository.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/customer/main/customer_orders_view_model.dart';
import 'package:pos/presentation/customer/main/customer_orders_widget.dart';
import 'package:pos/presentation/order/argument.dart';
import '../../../support/app_languages.dart';

/// One customer's bills, as pos-api lists them; offline while [offline].
class CustomerOrders implements OrderRepository {
  CustomerOrders(this.bills);

  final List<OrderSummary> bills;
  final asked = <String>[];
  bool offline = false;

  @override
  Future<List<OrderSummary>> getOrdersByCustomerCode(String code) async {
    asked.add(code);
    if (offline) throw const NetworkException(message: 'offline');
    return bills;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

OrderSummary _bill(String id, String code, {String status = ''}) =>
    OrderSummary(
      id: id,
      code: code,
      customerCode: 'CU001',
      customerName: 'สมหญิง',
      createdDate: '2026-12-20T10:00:00Z',
      total: 120,
      totalCost: 60,
      discount: 0,
      type: 'Cash',
      status: status,
    );

void main() {
  tearDown(() async => sl.reset());

  Future<List<Object?>> pump(WidgetTester tester, CustomerOrders orders) async {
    final opened = <Object?>[];
    sl.registerFactory(() => CustomerOrdersViewModel(orderRepo: orders));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [thaiLanguages],
      onGenerateRoute: (settings) {
        if (settings.name == orderDetailRoute) {
          opened.add(settings.arguments);
        }
        return MaterialPageRoute(builder: (_) => const Scaffold());
      },
      home: const Scaffold(body: CustomerOrdersWidget(customerCode: 'CU001')),
    ));
    await tester.pump();
    await tester.pump();
    return opened;
  }

  testWidgets('lists the customer\'s bills, asked for by their code',
      (tester) async {
    // Arrange
    final orders = CustomerOrders([
      _bill('o2', 'OD_002'),
      _bill('o1', 'OD_001', status: 'CANCELLED'),
    ]);

    // Act
    await pump(tester, orders);

    // Assert
    expect(orders.asked, ['CU001']);
    expect(find.text('OD_002'), findsOneWidget);
    expect(find.text('OD_001'), findsOneWidget);
    expect(find.text('ประวัติการซื้อ tab'), findsNothing);
  });

  testWidgets('a customer with no bills is told so', (tester) async {
    // Act
    await pump(tester, CustomerOrders(const []));

    // Assert
    expect(find.text('ยังไม่มีประวัติการซื้อ'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry that lists the bills',
      (tester) async {
    // Arrange
    final orders = CustomerOrders([_bill('o1', 'OD_001')])..offline = true;
    await pump(tester, orders);
    expect(find.byType(ErrorState), findsOneWidget);

    // Act
    orders.offline = false;
    await tester.tap(find.text('ลองใหม่'));
    await tester.pump();
    await tester.pump();

    // Assert
    expect(find.text('OD_001'), findsOneWidget);
  });

  testWidgets('tapping a bill opens it', (tester) async {
    // Arrange
    final opened = await pump(tester, CustomerOrders([_bill('o1', 'OD_001')]));

    // Act
    await tester.tap(find.text('OD_001'));
    await tester.pumpAndSettle();

    // Assert
    expect(opened.single, isA<OrderArgument>());
    expect((opened.single as OrderArgument).orderId, 'o1');
  });
}

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/error/exception.dart';
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/domain/repositories/customer_repository.dart';
import 'package:pos/presentation/home/main/customer_search.dart';
import 'package:pos/presentation/home/main/customer_search_view_model.dart';
import '../../../support/form_harness.dart';

class _Customers implements CustomerRepository {
  bool offline = true;

  @override
  Future<List<Customer>> getLocalCustomers() async {
    if (offline) throw const NetworkException(message: 'offline');
    return [
      Customer(
        id: '1',
        code: 'C1',
        name: 'สมชาย',
        address: '',
        phone: '',
        email: '',
        status: 'ACTIVE',
        type: 'General',
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  tearDown(() => sl.reset());

  testWidgets('offline, the picker says so and its retry lists the customers',
      (tester) async {
    // Arrange
    final customers = _Customers();
    sl.registerFactory(() => CustomerSearchViewModel(customerRepo: customers));
    await tester.pumpWidget(formPageApp(
        Scaffold(body: CustomerSearch(onSelected: (_) {}, onRefresh: (_) {}))));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้'), findsOneWidget);

    // Act
    customers.offline = false;
    await tester.tap(find.byIcon(Icons.refresh));
    await settleForm(tester);

    // Assert
    expect(find.text('สมชาย'), findsOneWidget);
  });
}

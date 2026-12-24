import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/model/order/order_summary.dart';
import 'package:pos/domain/repositories/order_repository.dart';
import 'package:pos/presentation/customer/main/customer_orders_view_model.dart';

/// Answers each customer's request when the test says so.
class HeldOrders implements OrderRepository {
  final pending = <String, Completer<List<OrderSummary>>>{};

  @override
  Future<List<OrderSummary>> getOrdersByCustomerCode(String code) =>
      (pending[code] = Completer<List<OrderSummary>>()).future;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

OrderSummary _bill(String code, String customerCode) => OrderSummary(
      id: code,
      code: code,
      customerCode: customerCode,
      customerName: '',
      createdDate: '2026-12-20T10:00:00Z',
      total: 10,
      totalCost: 5,
      discount: 0,
      type: 'Cash',
    );

void main() {
  test('a late answer for the previous customer leaves the current one\'s '
      'bills', () async {
    // Arrange
    final orders = HeldOrders();
    final viewModel = CustomerOrdersViewModel(orderRepo: orders);
    final first = viewModel.load('A');
    final second = viewModel.load('B');

    // Act: B answers first, then A
    orders.pending['B']!.complete([_bill('OD_B', 'B')]);
    await second;
    orders.pending['A']!.complete([_bill('OD_A', 'A')]);
    await first;

    // Assert
    expect(viewModel.orders.value!.map((o) => o.code), ['OD_B']);
  });

  test('a late failure for the previous customer shows no error', () async {
    // Arrange
    final orders = HeldOrders();
    final viewModel = CustomerOrdersViewModel(orderRepo: orders);
    final first = viewModel.load('A');
    final second = viewModel.load('B');

    // Act
    orders.pending['B']!.complete([_bill('OD_B', 'B')]);
    await second;
    orders.pending['A']!.completeError(Exception('offline'));
    await first;

    // Assert
    expect(viewModel.error.value, isNull);
    expect(viewModel.orders.value!.map((o) => o.code), ['OD_B']);
  });
}

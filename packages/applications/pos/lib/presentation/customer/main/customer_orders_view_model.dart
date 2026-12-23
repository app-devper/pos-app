// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:common/core/error/failure.dart';
import 'package:common/core/state/view_state.dart';

// Project imports:
import 'package:pos/domain/model/order/order_summary.dart';
import 'package:pos/domain/repositories/order_repository.dart';

/// A customer's purchase history: the bills pos-api recorded for them.
class CustomerOrdersViewModel {
  final OrderRepository orderRepo;

  CustomerOrdersViewModel({required this.orderRepo});

  /// Null while loading; empty when the customer has bought nothing.
  final _orders = ViewState<List<OrderSummary>?>(null);

  ValueListenable<List<OrderSummary>?> get orders => _orders;

  /// Non-null when the bills could not be loaded; the tab offers a retry.
  final _error = ViewState<String?>(null);

  ValueListenable<String?> get error => _error;

  /// Counts loads, so an answer that arrives after a newer load was asked
  /// for (another customer picked meanwhile) is dropped.
  int _load = 0;

  Future<void> load(String customerCode) async {
    final load = ++_load;
    _error.value = null;
    _orders.value = null;
    try {
      final orders = await orderRepo.getOrdersByCustomerCode(customerCode);
      if (load == _load) _orders.value = List.unmodifiable(orders);
    } on Exception catch (e) {
      if (load == _load) _error.value = toFailure(e).getMessage();
    }
  }

  void dispose() {
    _orders.dispose();
    _error.dispose();
  }
}

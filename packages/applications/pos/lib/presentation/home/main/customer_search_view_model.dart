// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:common/core/error/failure.dart';
import 'package:common/core/state/view_state.dart';

// Project imports:
import 'package:pos/domain/model/customer/customer.dart';

import 'package:pos/domain/repositories/customer_repository.dart';

class CustomerSearchViewModel {
  final CustomerRepository customerRepo;

  CustomerSearchViewModel({
    required this.customerRepo,
  });

  final _items = ViewState<List<Customer>?>(null);

  ValueListenable<List<Customer>?> get items => _items;

  /// Non-null when the customers could not be loaded and there are none to
  /// show; the picker says so and offers a retry.
  final _error = ViewState<String?>(null);

  ValueListenable<String?> get error => _error;

  List<Customer> _customers = [];
  String _query = '';

  Future<void> getCacheCustomers() async {
    _error.value = null;
    try {
      final customers = await customerRepo.getLocalCustomers();
      // A removed (archived) customer is not offered for a new sale.
      _customers = List.unmodifiable(
          customers.where((customer) => !customer.isArchived));
      // What was typed while the customers loaded still applies.
      searchCustomer(_query);
    } on Exception catch (e) {
      if (_items.value == null) _error.value = toFailure(e).getMessage();
    }
  }

  void searchCustomer(String term) {
    _query = term;
    if (term.isEmpty) {
      _items.value = _customers;
    } else {
      final lower = term.toLowerCase();
      _items.value = _customers
          .where((item) =>
              item.name.toLowerCase().contains(lower) ||
              item.phone.contains(term))
          .toList();
    }
  }

  void dispose() {
    _items.dispose();
    _error.dispose();
  }
}

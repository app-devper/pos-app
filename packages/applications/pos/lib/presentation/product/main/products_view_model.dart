// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:common/core/error/failure.dart';
import 'package:common/core/state/view_state.dart';

// Project imports:
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/presentation/product/main/product_list_row.dart';
import 'package:pos/presentation/product/main/products_state.dart';
import 'package:pos/domain/repositories/product_repository.dart';

class ProductsViewModel {
  final ProductRepository productRepo;

  ProductsViewModel({
    required this.productRepo,
  });

  /// Loading from the start: the page's first frame comes before its first
  /// load, and must not say the list is empty.
  final _state = ViewState<ProductsState>(const ProductsState(loading: true));
  StreamSubscription<void>? _changes;
  String _query = '';
  bool _sortBalance = false;

  /// What the search found, before the stock filter narrows it.
  List<Product> _found = const [];

  ValueListenable<ProductsState> get state => _state;

  /// Lists the catalogue matching [text], and keeps the list current: a
  /// change anywhere in the catalogue runs the same search again.
  Future<void> searchProduct(String text, bool sortBalance) async {
    _query = text;
    _sortBalance = sortBalance;
    _changes ??= productRepo.catalogueChanges
        .listen((_) => searchProduct(_query, _sortBalance));
    try {
      final data = await productRepo.getLocalProducts();
      final result = _searchProduct(text, List<Product>.of(data));
      if (sortBalance) {
        result.sort((a, b) => a.getQuantity().compareTo(b.getQuantity()));
      }
      _found = List.unmodifiable(result);
      _state.value = _state.value.copyWith(
        loading: false,
        items: _narrowed(_state.value.stockFilter),
        counts: _countsOf(_found),
        clearError: true,
      );
    } on Exception catch (e) {
      _state.value = _state.value
          .copyWith(loading: false, error: toFailure(e).getMessage());
    }
  }

  /// Narrows the list to [filter]; what was searched for still applies.
  void selectStockFilter(ProductStockFilter filter) {
    _state.value =
        _state.value.copyWith(stockFilter: filter, items: _narrowed(filter));
  }

  List<Product> _narrowed(ProductStockFilter filter) => switch (filter) {
        ProductStockFilter.all => _found,
        ProductStockFilter.low => _withLevel(StockLevel.low),
        ProductStockFilter.out => _withLevel(StockLevel.out),
      };

  List<Product> _withLevel(StockLevel level) => [
        for (final product in _found)
          if (_levelOf(product) == level) product,
      ];

  static StockLevel _levelOf(Product product) =>
      stockLevelOf(product.getQuantity(), product.minStock);

  static ProductStockCounts _countsOf(List<Product> products) {
    var low = 0;
    var out = 0;
    for (final product in products) {
      switch (_levelOf(product)) {
        case StockLevel.low:
          low++;
        case StockLevel.out:
          out++;
        case StockLevel.inStock:
          break;
      }
    }
    return (all: products.length, low: low, out: out);
  }

  List<Product> _searchProduct(String param, List<Product> data) {
    if (param.isEmpty) {
      return data;
    }
    final lower = param.toLowerCase();
    return data
        .where((item) =>
            item.name.toLowerCase().contains(lower) ||
            item.units.any((element) => element.barcode.contains(param)))
        .toList();
  }

  void dispose() {
    _changes?.cancel();
    _state.dispose();
  }
}

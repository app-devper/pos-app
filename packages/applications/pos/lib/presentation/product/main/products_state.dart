// Flutter imports:
import 'package:flutter/foundation.dart';

// Project imports:
import 'package:pos/domain/model/product/product.dart';

/// Which products the list shows by their stock: all, the ones at or under
/// their minimum, or the ones with none left.
enum ProductStockFilter { all, low, out }

/// How many products the search found, and how many of them are low or out.
typedef ProductStockCounts = ({int all, int low, int out});

@immutable
class ProductsState {
  final List<Product> items;
  final bool loading;
  final String? error;
  final ProductStockFilter stockFilter;
  final ProductStockCounts counts;

  const ProductsState({
    this.items = const [],
    this.loading = false,
    this.error,
    this.stockFilter = ProductStockFilter.all,
    this.counts = (all: 0, low: 0, out: 0),
  });

  ProductsState copyWith({
    List<Product>? items,
    bool? loading,
    String? error,
    bool clearError = false,
    ProductStockFilter? stockFilter,
    ProductStockCounts? counts,
  }) {
    return ProductsState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      stockFilter: stockFilter ?? this.stockFilter,
      counts: counts ?? this.counts,
    );
  }
}

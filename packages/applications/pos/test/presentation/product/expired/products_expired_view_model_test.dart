import 'dart:async';

import 'package:common/core/error/exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/product/product_lot.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/expired/products_expire_ui_model.dart';
import 'package:pos/presentation/product/expired/products_expired_view_model.dart';

ProductLot lot(String id, {double costPrice = 10, int quantity = 2}) {
  return ProductLot(
    id: id,
    productId: 'p1',
    lotNumber: 'L1',
    costPrice: costPrice,
    quantity: quantity,
    expireDate: '2027-01-01T00:00:00Z',
    notify: false,
  );
}

class FakeProductRepository implements ProductRepository {
  FakeProductRepository({this.lots = const []});

  final List<ProductLot> lots;
  GetLotsRangeParam? lastParam;

  @override
  Future<List<ProductLot>> getProductLots(GetLotsRangeParam param) async {
    lastParam = param;
    return lots;
  }

  @override
  Future<Product?> getLocalProductById(String productId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Answers each range only when the test completes it, in any order.
class _ScriptedLots extends FakeProductRepository {
  final pending = <Completer<List<ProductLot>>>[];

  @override
  Future<List<ProductLot>> getProductLots(GetLotsRangeParam param) {
    final answer = Completer<List<ProductLot>>();
    pending.add(answer);
    return answer.future;
  }
}

ProductsExpiredViewModel buildViewModel(FakeProductRepository repo) {
  return ProductsExpiredViewModel(
    productRepo: repo,
  );
}

DateTime startOf(GetLotsRangeParam param) =>
    DateTime.parse(param.startDate).toLocal();
DateTime endOf(GetLotsRangeParam param) =>
    DateTime.parse(param.endDate).toLocal();

void main() {
  test('initData offers every range the screen can filter by', () {
    final viewModel = buildViewModel(FakeProductRepository());

    viewModel.initData();

    expect(viewModel.state.value.ranges, hasLength(9));
    expect(viewModel.state.value.ranges.first.value, Range.expired90Day);
    expect(viewModel.state.value.ranges.last.value, Range.before240Days);
  });

  test('an already-expired range ends today and reaches back by its own length',
      () async {
    final repo = FakeProductRepository();
    final viewModel = buildViewModel(repo);
    final today = DateTime.now();
    final midnight = DateTime(today.year, today.month, today.day);

    await viewModel.selectRange(Range.expired30Day);

    expect(endOf(repo.lastParam!), midnight);
    expect(midnight.difference(startOf(repo.lastParam!)).inDays, 30);
  });

  test('an upcoming range starts tomorrow', () async {
    final repo = FakeProductRepository();
    final viewModel = buildViewModel(repo);
    final today = DateTime.now();
    final midnight = DateTime(today.year, today.month, today.day);

    await viewModel.selectRange(Range.before30Days);

    expect(startOf(repo.lastParam!), midnight.add(const Duration(days: 1)));
    expect(endOf(repo.lastParam!), midnight.add(const Duration(days: 31)));
  });

  test('"expires today" asks for today, not an empty window', () async {
    final repo = FakeProductRepository();
    final viewModel = buildViewModel(repo);
    final today = DateTime.now();
    final midnight = DateTime(today.year, today.month, today.day);

    await viewModel.selectRange(Range.today);

    expect(startOf(repo.lastParam!), midnight);
    expect(endOf(repo.lastParam!), midnight.add(const Duration(days: 1)));
  });

  test('total cost multiplies each lot by the quantity still held', () async {
    final repo = FakeProductRepository(lots: [
      lot('a', costPrice: 12.5, quantity: 4),
      lot('b', costPrice: 3, quantity: 10),
    ]);
    final viewModel = buildViewModel(repo);

    await viewModel.selectRange(Range.expired30Day);

    expect(viewModel.state.value.items, hasLength(2));
    expect(viewModel.state.value.totalCost, 12.5 * 4 + 3 * 10);
    expect(viewModel.state.value.loading, isFalse);
  });

  test('a slow answer for an earlier range does not replace the newer one',
      () async {
    // Arrange
    final repo = _ScriptedLots();
    final viewModel = buildViewModel(repo);
    final older = viewModel.selectRange(Range.expired90Day);
    final newer = viewModel.selectRange(Range.before30Days);

    // Act
    repo.pending[1].complete([lot('new')]);
    await newer;
    repo.pending[0].complete([lot('old')]);
    await older;

    // Assert
    expect(viewModel.state.value.items.single.id, 'new');
    expect(viewModel.state.value.loading, isFalse);
  });

  test('an earlier range that answers first does not end the loading',
      () async {
    final repo = _ScriptedLots();
    final viewModel = buildViewModel(repo);
    final older = viewModel.selectRange(Range.expired90Day);
    final newer = viewModel.selectRange(Range.before30Days);

    repo.pending[0].completeError(Exception('offline'));
    await older;
    expect(viewModel.state.value.loading, isTrue);

    repo.pending[1].complete([lot('new')]);
    await newer;
    expect(viewModel.state.value.items.single.id, 'new');
    expect(viewModel.state.value.loading, isFalse);
  });

  test('a range that fails to load does not show the previous range', () async {
    // Arrange
    final repo = _ScriptedLots();
    final viewModel = buildViewModel(repo);
    final first = viewModel.selectRange(Range.expired90Day);
    repo.pending[0].complete([lot('old')]);
    await first;

    // Act
    final failing = viewModel.selectRange(Range.before30Days);
    repo.pending[1].completeError(const NetworkException(message: 'offline'));
    await failing;
    final failed = viewModel.state.value;
    final retry = viewModel.retry();
    repo.pending[2].complete([lot('new')]);
    await retry;

    // Assert
    expect(failed.items, isEmpty);
    expect(failed.totalCost, 0);
    expect(failed.error, 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่');
    expect(viewModel.state.value.items.single.id, 'new');
    expect(viewModel.state.value.error, isNull);
  });
}

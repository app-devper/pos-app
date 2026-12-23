import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/model/order/order.dart';
import 'package:pos/domain/model/order/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/sale/sale.dart';
import 'package:pos/domain/model/sale/till.dart';
import 'package:pos/domain/repositories/order_repository.dart';
import 'package:pos/domain/usecase/order/checkout_sale_use_case.dart';
import 'package:pos/domain/model/customer/customer.dart';
import '../../../support/category_rules.dart';

class RecordingOrders implements OrderRepository {
  final gate = Completer<void>();
  final requests = <CreateOrderParam>[];
  Object? failure;

  @override
  Future<OrderResult> createOrder(CreateOrderParam param) async {
    requests.add(param);
    await gate.future;
    if (failure != null) throw failure!;
    return OrderResult(
      data: Order(
          id: 'recorded',
          code: 'OD-1',
          customerCode: '',
          customerName: '',
          createdDate: '',
          total: 10,
          totalCost: 5,
          discount: 0,
          type: 'Cash'),
      stocks: [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Sale saleWithLine({String category = ''}) => Sale()
  ..addLine(ProductUnitItem(
    id: 'product',
    name: 'Product',
    category: category,
    status: 'ACTIVE',
    createdDate: '',
    unit: ProductUnit(
        id: 'unit',
        productId: 'product',
        costPrice: 5,
        unit: 'TAB',
        size: 1,
        barcode: '111',
        volume: 0,
        volumeUnit: ''),
    prices: [
      ProductPrice(
          id: 'price',
          productId: 'product',
          unitId: 'unit',
          customerType: 'General',
          price: 10),
    ],
    stocks: [
      ProductStock(
          id: 'stock',
          unitId: 'unit',
          productId: 'product',
          receiveCode: '',
          sequence: 1,
          lotNumber: '',
          costPrice: 5,
          price: 10,
          import: 5,
          quantity: 5,
          expireDate: '',
          importDate: '')
    ],
  ));

void main() {
  test('completion belongs to the submitted Sale, without a view listener',
      () async {
    final till = Till();
    till.open.addLine(saleWithLine().lines.single.product);
    final submitted = till.open;
    final originalId = submitted.id;
    final orders = RecordingOrders();
    final checkout = CheckoutSaleUseCase(
        orderRepo: orders, categoryRepo: CategoryRules());
    final pending = checkout(submitted, tendered: 20, type: 'Cash');
    expect(checkout.isSubmitting(submitted), isTrue);
    till.switchTo(1);
    till.open.addLine(saleWithLine().lines.single.product);
    final parked = till.open;
    orders.gate.complete();
    expect(await pending, isA<SaleCheckoutRecorded>());
    expect(submitted.isEmpty, isTrue);
    expect(submitted.id, isNot(originalId));
    expect(orders.requests.single.saleId, originalId);
    expect(parked.lines, hasLength(1));
    expect(checkout.isSubmitting(submitted), isFalse);
  });

  test('failed recording leaves the Sale and id for retry', () async {
    final sale = saleWithLine();
    final id = sale.id;
    final orders = RecordingOrders()..failure = StateError('connection lost');
    final checkout = CheckoutSaleUseCase(
        orderRepo: orders, categoryRepo: CategoryRules());
    final pending = checkout(sale, tendered: 20, type: 'Cash');
    orders.gate.complete();
    await expectLater(pending, throwsStateError);
    expect(sale.lines, hasLength(1));
    expect(sale.id, id);
    expect(checkout.isSubmitting(sale), isFalse);
    orders.failure = null;
    expect(await checkout(sale, tendered: 20, type: 'Cash'),
        isA<SaleCheckoutRecorded>());
    expect(orders.requests.map((request) => request.saleId), [id, id]);
  });

  test('two callers cannot record the same pending Sale', () async {
    final sale = saleWithLine();
    final orders = RecordingOrders();
    final checkout = CheckoutSaleUseCase(
        orderRepo: orders, categoryRepo: CategoryRules());
    final pending = checkout(sale, tendered: 20, type: 'Cash');
    expect(await checkout(sale, tendered: 20, type: 'Cash'),
        isA<SaleCheckoutPending>());
    expect(orders.requests, hasLength(1));
    orders.gate.complete();
    await pending;
  });

  test('invalid tender or empty Sale never reaches recording', () async {
    final orders = RecordingOrders();
    final checkout = CheckoutSaleUseCase(
        orderRepo: orders, categoryRepo: CategoryRules());
    for (final tender in [1.0, double.nan, double.infinity]) {
      expect(await checkout(saleWithLine(), tendered: tender, type: 'Cash'),
          isA<SaleCheckoutRejected>());
    }
    expect(await checkout(Sale(), tendered: 20, type: 'Cash'),
        isA<SaleCheckoutRejected>());
    expect(orders.requests, isEmpty);
  });

  // A category set to ต้องระบุลูกค้าเมื่อขาย (pos-api#58) is sold only to a
  // named customer.
  // A unit added with no price list (pos-api creates none with it) rang up
  // at ฿0.00, and the sale went through.
  test('a line whose unit has no selling price is refused, naming it',
      () async {
    final orders = RecordingOrders()..gate.complete();
    final checkout =
        CheckoutSaleUseCase(orderRepo: orders, categoryRepo: CategoryRules());
    final line = saleWithLine().lines.single.product;
    final sale = Sale()
      ..addLine(ProductUnitItem(
        id: line.id,
        name: 'Product',
        category: '',
        status: line.status,
        createdDate: '',
        unit: line.unit,
        prices: const [],
        stocks: [
          for (final s in line.stocks)
            ProductStock(
                id: s.id,
                unitId: s.unitId,
                productId: s.productId,
                receiveCode: '',
                sequence: s.sequence,
                lotNumber: '',
                costPrice: 5,
                price: 0,
                import: s.import,
                quantity: s.quantity,
                expireDate: '',
                importDate: ''),
        ],
      ));

    final result = await checkout(sale, tendered: 0, type: 'Cash');

    expect(result, isA<SaleCheckoutRejected>());
    expect((result as SaleCheckoutRejected).message,
        'ยังไม่ได้ตั้งราคาขาย Product (TAB)');
    expect(orders.requests, isEmpty);
  });

  group('a category whose sale needs a customer', () {
    test('without a customer the sale is refused, naming the product',
        () async {
      final orders = RecordingOrders()..gate.complete();
      final checkout = CheckoutSaleUseCase(
          orderRepo: orders, categoryRepo: CategoryRules({'DANGER'}));
      final sale = saleWithLine(category: 'danger');

      final result = await checkout(sale, tendered: 10, type: 'Cash');

      expect(result, isA<SaleCheckoutRejected>());
      expect((result as SaleCheckoutRejected).message,
          'โปรดเลือกลูกค้าก่อนขาย Product');
      expect(orders.requests, isEmpty);
      expect(sale.isEmpty, isFalse, reason: 'the cart is kept');
    });

    test('with a customer it is recorded', () async {
      final orders = RecordingOrders()..gate.complete();
      final checkout = CheckoutSaleUseCase(
          orderRepo: orders, categoryRepo: CategoryRules({'DANGER'}));
      final sale = saleWithLine(category: 'DANGER')
        ..setCustomer(Customer(
            id: 'c1',
            code: 'C1',
            name: 'สมชาย',
            address: '',
            phone: '',
            email: '',
            status: 'ACTIVE',
            type: 'General'));

      final result = await checkout(sale, tendered: 10, type: 'Cash');

      expect(result, isA<SaleCheckoutRecorded>());
    });

    // Each question may cost a request to pos-api.
    test('each category is asked about once, however many lines', () async {
      final orders = RecordingOrders()..gate.complete();
      final rules = CategoryRules();
      final checkout =
          CheckoutSaleUseCase(orderRepo: orders, categoryRepo: rules);
      final sale = saleWithLine(category: 'Medicine');
      sale.addLine(_otherProduct(category: 'MEDICINE'));

      await checkout(sale, tendered: 100, type: 'Cash');

      expect(rules.asked, ['Medicine']);
    });
  });
}

ProductUnitItem _otherProduct({required String category}) {
  final line = saleWithLine(category: category).lines.single.product;
  return ProductUnitItem(
    id: 'other',
    name: 'Other',
    category: category,
    status: line.status,
    createdDate: '',
    unit: line.unit,
    prices: line.prices,
    stocks: line.stocks,
  );
}

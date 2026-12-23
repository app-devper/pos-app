import 'package:pos/domain/model/order/order.dart';
import 'package:pos/domain/model/sale/sale.dart';
import 'package:pos/domain/repositories/category_repository.dart';
import 'package:pos/domain/repositories/order_repository.dart';

sealed class SaleCheckoutResult {
  const SaleCheckoutResult();
}

final class SaleCheckoutRecorded extends SaleCheckoutResult {
  final OrderResult order;
  const SaleCheckoutRecorded(this.order);
}

final class SaleCheckoutRejected extends SaleCheckoutResult {
  final String message;
  const SaleCheckoutRejected(this.message);
}

final class SaleCheckoutPending extends SaleCheckoutResult {
  const SaleCheckoutPending();
}

/// Owns the Sale submitted, even if the cashier opens another Till slot or
/// the view goes away. A confirmed Order completes that exact Sale; a failed
/// request leaves it intact, with the same id for a safe retry.
class CheckoutSaleUseCase {
  CheckoutSaleUseCase({required this.orderRepo, required this.categoryRepo});

  final OrderRepository orderRepo;

  /// Which categories a sale must name a customer for (ต้องระบุลูกค้าเมื่อขาย).
  final CategoryRepository categoryRepo;
  final Set<Sale> _submitting = {};

  bool isSubmitting(Sale sale) => _submitting.contains(sale);

  Future<SaleCheckoutResult> call(
    Sale sale, {
    required double tendered,
    required String type,
  }) async {
    if (isSubmitting(sale)) return const SaleCheckoutPending();
    if (sale.isEmpty) return const SaleCheckoutRejected('ไม่มีสินค้าในบิล');
    if (!tendered.isFinite || !sale.covers(tendered)) {
      return const SaleCheckoutRejected('คุณรับเงินน้อยกว่ายอดราคาสินค้า');
    }
    final unpriced = _unpricedLine(sale);
    if (unpriced != null) {
      return SaleCheckoutRejected('ยังไม่ได้ตั้งราคาขาย $unpriced');
    }
    // Held from here: the category check awaits, and a second tap meanwhile
    // must not submit the same Sale again.
    _submitting.add(sale);
    try {
      final needsCustomer = await _lineNeedingCustomer(sale);
      if (needsCustomer != null) {
        return SaleCheckoutRejected('โปรดเลือกลูกค้าก่อนขาย $needsCustomer');
      }
      final submitted = sale.toOrder(tendered: tendered, type: type);
      final result = await orderRepo.createOrder(submitted);
      sale.clear();
      return SaleCheckoutRecorded(result);
    } finally {
      _submitting.remove(sale);
    }
  }

  /// The first line whose unit has no selling price at all (no price list,
  /// no lot price), as `<product> (<unit>)`: it would sell at ฿0.00.
  static String? _unpricedLine(Sale sale) {
    for (final line in sale.lines) {
      if (line.priceType.type.isEmpty && line.priceType.price <= 0) {
        return '${line.product.name} (${line.product.unit.unit})';
      }
    }
    return null;
  }

  /// The name of the first line whose category needs a customer, when the
  /// Sale names none.
  Future<String?> _lineNeedingCustomer(Sale sale) async {
    if (sale.customer != null) return null;
    // Each category once: a question may cost a request to pos-api.
    final asked = <String, bool>{};
    for (final line in sale.lines) {
      final code = line.product.category;
      final needs = asked[code.toLowerCase()] ??=
          await categoryRepo.requireCustomerOrder(code);
      if (needs) return line.product.name;
    }
    return null;
  }
}

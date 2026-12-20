// pos-api's delete only marks a supplier INACTIVE and keeps listing it; the
// app leaves deleted suppliers out where one is chosen.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/supplier/supplier.dart';

Supplier _supplier(String id, {String status = 'ACTIVE'}) => Supplier(
    id: id, name: 'name-$id', address: '', phone: '', taxId: '', status: status);

void main() {
  test('a supplier marked INACTIVE is deleted; any other status is not', () {
    expect(_supplier('1', status: 'INACTIVE').isDeleted, isTrue);
    expect(_supplier('1').isDeleted, isFalse);
    expect(_supplier('1', status: '').isDeleted, isFalse,
        reason: 'a supplier stored before statuses existed');
  });

  test('a receipt offers the suppliers not deleted, and keeps its own', () {
    final all = [
      _supplier('a'),
      _supplier('gone', status: 'INACTIVE'),
      _supplier('own', status: 'INACTIVE'),
    ];

    expect([for (final s in pickableSuppliers(all, keepId: 'own')) s.id],
        ['a', 'own']);
    expect([for (final s in pickableSuppliers(all)) s.id],
        ['a']);
  });
}

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/data/repositories/supplier_mapper.dart';

void main() {
  test('a supplier carries its status, and none reads as not deleted', () {
    final deleted = <String, dynamic>{
      'id': 's1',
      'name': 'ร้านยา',
      'address': '',
      'phone': '',
      'taxId': '',
      'status': 'INACTIVE',
    }.toSupplierDomain();
    final legacy = <String, dynamic>{
      'id': 's2',
      'name': 'ร้านเก่า',
      'address': '',
      'phone': '',
      'taxId': '',
    }.toSupplierDomain();

    expect(deleted.isDeleted, isTrue);
    expect(legacy.isDeleted, isFalse);
  });
}

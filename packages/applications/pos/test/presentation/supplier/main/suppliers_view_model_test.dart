import 'package:common/core/error/exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/model/supplier/param.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/repositories/supplier_repository.dart';
import 'package:pos/presentation/supplier/main/suppliers_view_model.dart';

class FakeSupplierRepository implements SupplierRepository {
  final List<Supplier> suppliers;
  final Object? throws;

  FakeSupplierRepository({this.suppliers = const [], this.throws});

  @override
  Future<List<Supplier>> getSuppliers() async {
    final error = throws;
    if (error != null) {
      throw error;
    }
    return suppliers;
  }

  @override
  Future<Supplier> createSupplier(SupplierParam param) =>
      throw UnimplementedError();

  @override
  Future<Supplier> updateSupplierInfo(SupplierParam param) =>
      throw UnimplementedError();

  @override
  Future<Supplier> getSupplierInfo() => throw UnimplementedError();

  @override
  Future<List<Supplier>> getLocalSuppliers() => throw UnimplementedError();

  @override
  Future<Supplier> getSupplierById(String supplierId) =>
      throw UnimplementedError();

  @override
  Future<Supplier?> getLocalSupplierById(String supplierId) =>
      throw UnimplementedError();

  @override
  Future<Supplier> updateSupplierById(String supplierId, SupplierParam param) =>
      throw UnimplementedError();

  @override
  Future<Supplier> removeSupplierById(String supplierId) =>
      throw UnimplementedError();
}

Supplier buildSupplier(String id) {
  return Supplier(id: id, name: 'name-$id', address: '', phone: '', taxId: '');
}

SuppliersViewModel buildViewModel(SupplierRepository repo) {
  return SuppliersViewModel(
    supplierRepo: repo,
  );
}

void main() {
  test('getSuppliers populates items and clears loading', () async {
    final vm = buildViewModel(
      FakeSupplierRepository(
          suppliers: [buildSupplier('1'), buildSupplier('2')]),
    );

    await vm.getSuppliers();

    expect(vm.state.value.loading, isFalse);
    expect(vm.state.value.items, hasLength(2));
  });

  // pos-api's delete only marks a supplier INACTIVE and still lists it.
  test('a deleted supplier is not listed', () async {
    final vm = buildViewModel(FakeSupplierRepository(suppliers: [
      buildSupplier('1'),
      Supplier(
          id: '2',
          name: 'name-2',
          address: '',
          phone: '',
          taxId: '',
          status: 'INACTIVE'),
    ]));

    await vm.getSuppliers();

    expect([for (final s in vm.state.value.items) s.id], ['1']);
  });

  test(
      'getSuppliers a failure with nothing listed is held as the page\'s error',
      () async {
    final vm = buildViewModel(
      FakeSupplierRepository(
          throws: const NetworkException(message: 'offline')),
    );

    final errors = <String>[];
    vm.errors.listen(errors.add);

    await vm.getSuppliers();
    await Future<void>.delayed(Duration.zero);

    expect(vm.state.value.loading, isFalse);
    expect(vm.state.value.error, isNotNull,
        reason: 'the page shows the failure with a retry, not an empty list');
    expect(errors, isEmpty, reason: 'no snackbar over the error state');
    expect(vm.state.value.items, isEmpty);
  });
}

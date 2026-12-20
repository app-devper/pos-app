/// pos-api's delete only sets a supplier to this status, and keeps listing it.
const supplierDeletedStatus = 'INACTIVE';

class Supplier {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String taxId;

  /// As pos-api has it; empty for a supplier stored before statuses existed.
  final String status;

  Supplier({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.taxId,
    this.status = '',
  });

  bool get isDeleted => status == supplierDeletedStatus;
}

/// The suppliers that may be chosen: those not deleted, and [keepId] (a
/// receipt's stored supplier), deleted or not, so an old receipt keeps it.
List<Supplier> pickableSuppliers(List<Supplier> all, {String? keepId}) =>
    [for (final s in all) if (!s.isDeleted || s.id == keepId) s];

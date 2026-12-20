// Category and supplier clean-up through the app's own repositories: the
// same API calls the จัดการ lists make, usable after the app is unmounted.

// Package imports:
import 'package:common/injection.dart';

// Project imports:
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/repositories/category_repository.dart';
import 'package:pos/domain/repositories/supplier_repository.dart';

/// Every category named exactly [name], as the server lists them.
Future<List<Category>> categoriesNamed(String name) async {
  final categories = await getIt()<CategoryRepository>().getCategories();
  return categories.where((c) => c.name == name).toList();
}

/// Removes every category named exactly [name]; nothing when there is none
/// (the test may already have removed it through the screens).
Future<void> removeCategoriesNamed(String name) async {
  for (final category in await categoriesNamed(name)) {
    await getIt()<CategoryRepository>().removeCategoryById(category.id);
  }
}

/// Every supplier named exactly [name], as the server lists them.
Future<List<Supplier>> suppliersNamed(String name) async {
  final suppliers = await getIt()<SupplierRepository>().getSuppliers();
  return suppliers.where((s) => s.name == name).toList();
}

/// Deletes every supplier named exactly [name] not deleted yet; nothing when
/// there is none. pos-api keeps a deleted supplier, marked INACTIVE.
Future<void> removeSuppliersNamed(String name) async {
  for (final supplier in await suppliersNamed(name)) {
    if (supplier.isDeleted) continue;
    await getIt()<SupplierRepository>().removeSupplierById(supplier.id);
  }
}

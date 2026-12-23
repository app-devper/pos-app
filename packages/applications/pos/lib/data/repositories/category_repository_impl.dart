// Package imports:
import 'package:common/core/network/error_mapper.dart';

// Project imports:
import 'package:pos/data/datasource/network/pos_service.dart';
import 'package:pos/data/repositories/cached_list.dart';
import 'package:pos/data/repositories/category_mapper.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/category_catalogue.dart';
import 'package:pos/domain/model/category/param.dart';
import 'package:pos/domain/repositories/category_repository.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final PosService posService;

  /// Filled with every list loaded, for the product names, forms and
  /// checkout that read it.
  final CategoryCatalogue catalogue;
  final _categories = CachedList<Category>();

  CategoryRepositoryImpl({
    required this.posService,
    CategoryCatalogue? catalogue,
  }) : catalogue = catalogue ?? categoryCatalogue;

  @override
  Future<Category> createCategory(CategoryParam param) async {
    final response = await posService.createCategory(param.toCategoryRequest());
    final result =
        (jsonOrThrow(response) as Map<String, dynamic>).toCategoryDomain();
    _categories.invalidate();
    return result;
  }

  @override
  Future<List<Category>> getCategories() async {
    final session = catalogue.session;
    final categories = await _categories.refresh(() async {
      final response = await posService.getCategories();
      return (jsonOrThrow(response) as List).toCategoriesDomain();
    });
    // What the cache kept: a read that a write overtook never replaces a
    // newer one, here as there. Nor does a read whose session has ended.
    if (catalogue.session == session) catalogue.update(categories);
    return categories;
  }

  @override
  Future<Category> getCategoryById(String categoryId) async {
    final response = await posService.getCategoryById(categoryId);
    return (jsonOrThrow(response) as Map<String, dynamic>).toCategoryDomain();
  }

  @override
  Future<Category> removeCategoryById(String categoryId) async {
    final response = await posService.removeCategoryById(categoryId);
    final result =
        (jsonOrThrow(response) as Map<String, dynamic>).toCategoryDomain();
    _categories.invalidate();
    return result;
  }

  @override
  Future<Category> updateCategoryById(
      String categoryId, CategoryParam param) async {
    final response = await posService.updateCategoryById(
        categoryId, param.toCategoryRequest());
    final result =
        (jsonOrThrow(response) as Map<String, dynamic>).toCategoryDomain();
    _categories.invalidate();
    return result;
  }

  @override
  Future<Category> updateDefaultCategoryById(String categoryId) async {
    final response = await posService.updateDefaultCategoryId(categoryId);
    final result =
        (jsonOrThrow(response) as Map<String, dynamic>).toCategoryDomain();
    _categories.invalidate();
    return result;
  }

  @override
  Future<bool> requireCustomerOrder(String? value) async {
    try {
      await getLocalCategories();
    } on Exception catch (_) {
      // Judged by the categories last loaded: a sale must not wait on the
      // categories list while pos-api can still record it.
    }
    // Codes are compared ignoring case: pos-api stores them upper-cased.
    return catalogue.requiresCustomer(value ?? '');
  }

  @override
  Future<List<Category>> getLocalCategories() async {
    if (_categories.needsRefresh) {
      return getCategories();
    }
    return Future.value(_categories.items);
  }
}

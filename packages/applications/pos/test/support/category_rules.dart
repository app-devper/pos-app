// Package imports:
import 'package:pos/domain/repositories/category_repository.dart';

/// Categories whose sale needs a customer: those whose code is in [codes]
/// (compared ignoring case, as the app does); none by default.
class CategoryRules implements CategoryRepository {
  CategoryRules([this.codes = const {}]);

  final Set<String> codes;

  /// The codes asked about, in order.
  final List<String> asked = [];

  @override
  Future<bool> requireCustomerOrder(String? value) async {
    asked.add(value ?? '');
    return codes.any((c) => c.toLowerCase() == (value ?? '').toLowerCase());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

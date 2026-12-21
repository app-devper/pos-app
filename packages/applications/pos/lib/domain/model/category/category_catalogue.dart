// Flutter imports:
import 'package:flutter/foundation.dart' show ValueNotifier;

// Project imports:
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/core/core.dart';

/// The categories a product may have: pos-api's, as last loaded, or the
/// app's built-in ones until the server has answered (owner, 2026-12-21:
/// products use the server's categories).
///
/// Codes are compared ignoring case: pos-api stores them upper-cased, and a
/// product saved with a built-in code (`Medicine`) is in `MEDICINE`.
class CategoryCatalogue extends ValueNotifier<List<Category>> {
  CategoryCatalogue() : super(_builtIn);

  static final List<Category> _builtIn = List.unmodifiable([
    for (final (index, type) in categoryTypes.indexed)
      Category(
        id: '',
        name: type.name,
        value: type.type,
        description: '',
        isDefault: index == 0,
        requireCustomerOrder: false,
      ),
  ]);

  /// Takes the server's [categories], the default first; an empty answer
  /// keeps the built-in ones.
  void update(List<Category> categories) {
    if (categories.isEmpty) {
      value = _builtIn;
      return;
    }
    value = List.unmodifiable([
      ...categories.where((c) => c.isDefault),
      ...categories.where((c) => !c.isDefault),
    ]);
  }

  /// Back to the built-in categories: the session that loaded these ended.
  /// A read it started that answers later is told apart by [session].
  void forget() {
    _session++;
    value = _builtIn;
  }

  /// Which session the catalogue serves; [forget] moves it on.
  int get session => _session;
  int _session = 0;

  /// The category with [code]; the default one when there is none.
  Category categoryOf(String code) {
    final wanted = code.toLowerCase();
    for (final category in value) {
      if (category.value.toLowerCase() == wanted) return category;
    }
    return value.first;
  }

  /// [categoryOf] as a form's choice: the very one in [options], so a
  /// dropdown finds its value among its items.
  ItemType itemOf(String code) =>
      options[value.indexOf(categoryOf(code))];

  /// A product form's choices for a product filed under [code], and which
  /// one it is. A code the shop no longer lists is kept as a choice of its
  /// own, at the end, so saving the form leaves the product where it was.
  ({List<ItemType> options, ItemType selected}) choicesFor(String code) {
    if (code.isEmpty || _lists(code)) {
      return (options: options, selected: itemOf(code));
    }
    final kept = ItemType(name: code, type: code);
    return (options: List.unmodifiable([...options, kept]), selected: kept);
  }

  bool _lists(String code) {
    final wanted = code.toLowerCase();
    return value.any((c) => c.value.toLowerCase() == wanted);
  }

  bool isDefault(String code) => identical(categoryOf(code), value.first);

  /// Whether a sale of a product in [code] must name a customer.
  bool requiresCustomer(String code) {
    final wanted = code.toLowerCase();
    return value.any(
        (c) => c.value.toLowerCase() == wanted && c.requireCustomerOrder);
  }

  /// The choices of a product form, the default first; the same instances
  /// until the next [update].
  List<ItemType> get options {
    final cached = _options;
    if (cached != null && identical(_optionsOf, value)) return cached;
    _optionsOf = value;
    return _options = List.unmodifiable(
        [for (final c in value) ItemType(name: c.name, type: c.value)]);
  }

  List<ItemType>? _options;
  List<Category>? _optionsOf;
}

/// The app's one catalogue: [CategoryRepository] fills it whenever it loads
/// the categories; product names, forms and checkout read it.
final categoryCatalogue = CategoryCatalogue();

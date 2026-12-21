// Products take their category from pos-api's categories (owner, 2026-12-21);
// the catalogue holds the latest list, and the app's built-in one until then.

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/category_catalogue.dart';

Category _category(String value, String name,
        {bool isDefault = false, bool requireCustomerOrder = false}) =>
    Category(
        id: value,
        name: name,
        value: value,
        description: '',
        isDefault: isDefault,
        requireCustomerOrder: requireCustomerOrder);

void main() {
  test('before the server answers, the built-in categories', () {
    final catalogue = CategoryCatalogue();

    expect(catalogue.itemOf('Medicine').name, 'ยารักษาโรค');
    expect(catalogue.itemOf('unknown').name, 'ไม่ระบุประเภท');
    expect(catalogue.requiresCustomer('Medicine'), isFalse);
  });

  test('the server\'s categories by code, ignoring case', () {
    final catalogue = CategoryCatalogue()
      ..update([
        _category('MEDICINE', 'ยา'),
        _category('NONE', 'ไม่ระบุ', isDefault: true),
        _category('DANGER', 'ยาอันตราย', requireCustomerOrder: true),
      ]);

    expect(catalogue.itemOf('Medicine').name, 'ยา',
        reason: 'a product saved with the built-in code');
    expect(catalogue.itemOf('danger').name, 'ยาอันตราย');
    expect(catalogue.itemOf('gone').name, 'ไม่ระบุ',
        reason: 'an unknown code reads as the default category');
    expect(catalogue.requiresCustomer('DANGER'), isTrue);
    expect(catalogue.requiresCustomer('Medicine'), isFalse);
    expect([for (final o in catalogue.options) o.type],
        ['NONE', 'MEDICINE', 'DANGER'],
        reason: 'the default first, then in the server\'s order');
    expect(catalogue.isDefault('none'), isTrue);
  });

  test('an empty answer keeps the built-in categories', () {
    final catalogue = CategoryCatalogue()..update(const []);

    expect(catalogue.itemOf('FoodDrink').name, 'อาหาร/เครื่องดื่ม');
    expect(catalogue.options.first.type, 'None');
  });

  // A product form's dropdown finds its value among its items by identity.
  test('a product\'s category is one of the form\'s choices', () {
    final catalogue = CategoryCatalogue()
      ..update([_category('MEDICINE', 'ยา', isDefault: true)]);

    expect(catalogue.options, contains(same(catalogue.itemOf('medicine'))));
    expect(catalogue.options, contains(same(catalogue.itemOf('unknown'))));
  });

  // Saving the form must not move the product to the default category
  // just because the shop deleted the one it is in.
  test('a product in a category the shop no longer lists keeps it on its form',
      () {
    final catalogue = CategoryCatalogue()
      ..update([_category('NONE', 'ไม่ระบุ', isDefault: true)]);

    final choices = catalogue.choicesFor('GONE');

    expect(choices.selected.type, 'GONE');
    expect(choices.options, contains(same(choices.selected)));
    expect([for (final o in choices.options) o.type], ['NONE', 'GONE']);
  });

  test('a product in a listed category, or in none, chooses among the shop\'s',
      () {
    final catalogue = CategoryCatalogue()
      ..update([
        _category('NONE', 'ไม่ระบุ', isDefault: true),
        _category('MEDICINE', 'ยา'),
      ]);

    final known = catalogue.choicesFor('Medicine');
    final none = catalogue.choicesFor('');

    expect(known.options, same(catalogue.options));
    expect(known.selected, same(catalogue.itemOf('MEDICINE')));
    expect(none.options, same(catalogue.options));
    expect(none.selected, same(catalogue.options.first));
  });
}

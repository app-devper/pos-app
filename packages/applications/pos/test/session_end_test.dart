// What one sign-in loaded belongs to its Client: a user of another Client
// signing in next on the same device must not see the products, customers,
// categories or open sale of the last one.

// Package imports:
import 'package:common/config/app_config.dart';
import 'package:common/config/network_config.dart';
import 'package:common/core/network/custom_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:um/data/datasource/session/app_session.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/data/repositories/cached_list.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/category_catalogue.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/sale/till.dart';
import 'package:pos/domain/repositories/customer_repository.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/domain/usecase/order/checkout_sale_use_case.dart';

import 'support/selling_products.dart';

class _NetworkConfig implements NetworkConfig {
  @override
  Map<String, String> getHeaders(Uri uri) => const {};

  @override
  bool isDebug() => false;

  @override
  String getHostApp() => 'http://pos.test';

  @override
  String getHostUm() => 'http://um.test';
}

void main() {
  setUp(() async {
    await sl.reset();
    sl.registerLazySingleton<AppSession>(() => AppSession(AppConfig(
        apiUrl: 'http://um.test',
        logo: '',
        name: '',
        system: 'POS',
        home: '')));
    sl.registerLazySingleton<NetworkConfig>(() => _NetworkConfig());
    sl.registerLazySingleton<CustomClient>(() => CustomClient(
        inner: MockClient((_) async => http.Response('[]', 200))));
    await initPos();
  });

  tearDown(() async {
    categoryCatalogue.update(const []);
    await sl.reset();
  });

  test('a session that ends takes what it loaded with it', () async {
    // Arrange: what the last Client's session left
    final product = sellingProduct('a');
    sl<Till>().open.addLine(product.toProductItems().single);
    sl<CachedList<Product>>().fill([product]);
    final products = sl<ProductRepository>();
    final customers = sl<CustomerRepository>();
    final checkout = sl<CheckoutSaleUseCase>();
    categoryCatalogue.update([
      Category(
          id: 'c1',
          name: 'ยาอันตราย',
          value: 'DANGER',
          description: '',
          isDefault: true,
          requireCustomerOrder: true),
    ]);

    // Act
    sl<AppSession>().clear();
    await pumpEventQueue();

    // Assert
    expect(sl<Till>().open.isEmpty, isTrue, reason: 'the open sale');
    expect(sl<CachedList<Product>>().isEmpty, isTrue, reason: 'products');
    expect(sl<ProductRepository>(), isNot(same(products)));
    expect(sl<CustomerRepository>(), isNot(same(customers)),
        reason: 'the customers cached with it');
    expect(sl<CheckoutSaleUseCase>(), isNot(same(checkout)));
    expect(categoryCatalogue.requiresCustomer('DANGER'), isFalse,
        reason: 'the built-in categories again');
  });
}

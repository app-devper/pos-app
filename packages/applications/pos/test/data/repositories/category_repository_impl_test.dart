import 'dart:async';

import 'package:common/config/network_config.dart';
import 'package:common/core/error/exception.dart';
import 'package:common/core/network/custom_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos/data/datasource/network/pos_service.dart';
import 'package:pos/data/repositories/category_repository_impl.dart';
import 'package:pos/domain/model/category/category_catalogue.dart';
import 'package:pos/domain/model/category/param.dart';

class FakeNetworkConfig implements NetworkConfig {
  @override
  Map<String, String> getHeaders(Uri uri) =>
      {'Content-Type': 'application/json'};

  @override
  bool isDebug() => false;

  @override
  String getHostApp() => 'http://pos.test';

  @override
  String getHostUm() => 'http://um.test';
}

CategoryRepositoryImpl buildRepo(http.Response Function(http.Request) handler,
    {CategoryCatalogue? catalogue}) {
  final client =
      CustomClient(inner: MockClient((request) async => handler(request)));
  final service =
      PosService(networkConfig: FakeNetworkConfig(), client: client);
  return CategoryRepositoryImpl(
      posService: service, catalogue: catalogue ?? CategoryCatalogue());
}

const categoryBody =
    '{"id":"c1","name":"ยาเม็ด","value":"TABLET","description":"","default":false,"requireCustomerOrder":true}';
const jsonUtf8Headers = {'content-type': 'application/json; charset=utf-8'};

void main() {
  test('getCategories maps the response array', () async {
    final repo = buildRepo((request) =>
        http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers));

    final categories = await repo.getCategories();

    expect(categories, hasLength(1));
    expect(categories.first.name, 'ยาเม็ด');
    expect(categories.first.requireCustomerOrder, isTrue);
  });

  // A pos-api from before app-devper/pos-api#58 answers neither
  // description nor requireCustomerOrder; adding a category crashed on it.
  test('a category answered without description or requireCustomerOrder maps',
      () async {
    final repo = buildRepo((request) => http.Response(
        '{"id":"c1","name":"ยาเม็ด","value":"TABLET","default":false}', 200,
        headers: jsonUtf8Headers));

    final category = await repo.createCategory(CategoryParam(
        name: 'ยาเม็ด', value: 'TABLET', requireCustomerOrder: false));

    expect(category.description, '');
    expect(category.requireCustomerOrder, isFalse);
  });

  test('getCategoryById throws NotFoundException on 404', () async {
    final repo =
        buildRepo((request) => http.Response('{"error":"not found"}', 404));

    await expectLater(
        repo.getCategoryById('missing'), throwsA(isA<NotFoundException>()));
  });

  test('getCategories throws AuthException on 401', () async {
    final repo = buildRepo((request) =>
        http.Response('{"code":"UM-401","message":"session expired"}', 401));

    await expectLater(repo.getCategories(), throwsA(isA<AuthException>()));
  });

  test('getLocalCategories reuses the cached list', () async {
    var networkCalls = 0;
    final repo = buildRepo((request) {
      networkCalls = networkCalls + 1;
      return http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers);
    });

    await repo.getCategories();
    final cached = await repo.getLocalCategories();

    expect(networkCalls, 1);
    expect(cached, hasLength(1));
  });

  test('requireCustomerOrder resolves from the cached category value',
      () async {
    final repo = buildRepo((request) =>
        http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers));

    expect(await repo.requireCustomerOrder('TABLET'), isTrue);
    expect(await repo.requireCustomerOrder('OTHER'), isFalse);
  });

  test('a product saved with a built-in code is in the server\'s category',
      () async {
    final repo = buildRepo((request) =>
        http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers));

    expect(await repo.requireCustomerOrder('Tablet'), isTrue);
  });

  test('loading the categories fills the catalogue', () async {
    final catalogue = CategoryCatalogue();
    final repo = buildRepo(
        (request) =>
            http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers),
        catalogue: catalogue);

    await repo.getCategories();

    expect(catalogue.itemOf('tablet').name, 'ยาเม็ด');
    expect(catalogue.requiresCustomer('TABLET'), isTrue);
  });

  // The categories screen refetched after a write, and the launch's slower
  // read lands last: it must not put the list from before the write back.
  test('a read that a write overtook leaves the catalogue as the newer read',
      () async {
    final catalogue = CategoryCatalogue();
    final slow = Completer<http.Response>();
    var reads = 0;
    final client = CustomClient(
        inner: MockClient((request) async {
      if (request.method == 'POST') {
        return http.Response(categoryBody, 200, headers: jsonUtf8Headers);
      }
      reads++;
      if (reads == 1) return slow.future;
      return http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers);
    }));
    final repo = CategoryRepositoryImpl(
        posService:
            PosService(networkConfig: FakeNetworkConfig(), client: client),
        catalogue: catalogue);

    final launch = repo.getCategories();
    await repo.createCategory(CategoryParam(
        name: 'ยาเม็ด', value: 'TABLET', requireCustomerOrder: true));
    await repo.getCategories();
    slow.complete(http.Response('[]', 200, headers: jsonUtf8Headers));
    await launch;

    expect(catalogue.requiresCustomer('TABLET'), isTrue);
  });

  // A sale must still go through when pos-api cannot list the categories.
  test('categories that cannot be read are judged as last loaded', () async {
    var fail = false;
    final repo = buildRepo((request) {
      if (request.method == 'POST') {
        return http.Response(categoryBody, 200, headers: jsonUtf8Headers);
      }
      if (fail) return http.Response('{"error":"down"}', 503);
      return http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers);
    });
    await repo.getCategories();
    await repo.createCategory(CategoryParam(
        name: 'ยาเม็ด', value: 'TABLET', requireCustomerOrder: true));
    fail = true;

    expect(await repo.requireCustomerOrder('TABLET'), isTrue);
    expect(await repo.requireCustomerOrder('OTHER'), isFalse);
  });

  // Signed out while the categories were loading: the old Client's list
  // must not come back into the catalogue the next one starts from.
  test('a read that outlives its session leaves the catalogue alone',
      () async {
    final catalogue = CategoryCatalogue();
    final slow = Completer<http.Response>();
    final client =
        CustomClient(inner: MockClient((request) async => slow.future));
    final repo = CategoryRepositoryImpl(
        posService:
            PosService(networkConfig: FakeNetworkConfig(), client: client),
        catalogue: catalogue);

    final read = repo.getCategories();
    catalogue.forget();
    slow.complete(
        http.Response('[$categoryBody]', 200, headers: jsonUtf8Headers));
    await read;

    expect(catalogue.requiresCustomer('TABLET'), isFalse);
    expect(catalogue.options.first.type, 'None');
  });
}

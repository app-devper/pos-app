// A product's lots, on its สต็อก tab: a lot is added by hand, its price
// changed, what it holds set, the lots put in order, and the lot emptied
// and deleted, each checked on screen and against pos-api. Run with
// tools/e2e/run.sh <local|hosted> stock_lots_test.dart.
//
// Everything touched is the run's own product and the kept "E2E
// supplier", so the hosted target runs all of it.
//
// On hand, read on the tab after each step:
//   10 (received lot L) → add lot B of 5 → 15 → B set to 3 → 13
//      → B set to 0 → 10 → B deleted → 10

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/domain/model/product/product.dart';
import 'support/api/product_api.dart';
import 'support/app.dart';
import 'support/env.dart';
import 'support/fixtures.dart';
import 'support/robots/product_robot.dart';
import 'support/robots/shell_robot.dart';
import 'support/robots/stock_lot_robot.dart';
import 'support/run_data.dart';

final _product = RunData.name('lot product');
// The lot form keeps 20 characters of a lot number (a GS1 lot's longest).
// The run id is a timestamp and a process id of any length: its last 19
// characters keep the process id, which tells runs of one second apart.
final _lot = 'B${_lastChars(E2EEnv.runId.replaceAll('-', ''), 19)}';

String _lastChars(String text, int count) =>
    text.length <= count ? text : text.substring(text.length - count);

void main() {
  initE2E();

  setUpAll(() => deleteProductAfterFile(_product));

  testWidgets(
      'a lot added by hand is priced, set, put first, emptied and deleted',
      (tester) async {
    // Arrange: 10 received under lot L
    final shell = await _signedInShell(tester);
    final stocked =
        await stockProduct(shell, what: 'lot product', barcodeNumber: 10);
    final products = ProductRobot(shell);
    await products.open(_product);
    await products.openTab('สต็อก');
    final lots = StockLotRobot(products);
    final unit = stocked.unit;

    // Act: 5 more by hand
    await lots.addLot(quantity: 5, lot: _lot, expiry: _expiryInTwoYears());

    // Assert
    expect(products.stockTotal(15, unit), findsOneWidget);
    expect((await _row(_lot)).quantity, 5);

    // Act: its own price
    await lots.changeLotPrice(_lot, 30);

    // Assert
    final priced = await _row(_lot);
    expect(priced.price, 30);
    expect(priced.quantity, 5, reason: 'a price change moves no stock');

    // Act: it holds 3
    await lots.setOnHand(_lot, 3);

    // Assert
    expect(products.stockTotal(13, unit), findsOneWidget);
    expect((await _row(_lot)).quantity, 3);

    // Act: it is sold from first
    final before = await lots.openSequence();
    expect(before, hasLength(2));
    final from = before.indexWhere((t) => t.startsWith('ล็อต $_lot '));
    expect(from, 1, reason: 'the newer lot comes second: $before');
    expect(before.first, startsWith('ล็อต ${stocked.lot} '),
        reason: 'two lots received today are told apart by their numbers');
    await lots.moveToTopAndConfirm(from);

    // Assert
    final rows = await stockRowsOf(_product);
    final added = rows.singleWhere((r) => r.lotNumber == _lot);
    final received = rows.singleWhere((r) => r.lotNumber == stocked.lot);
    expect(added.sequence, lessThan(received.sequence),
        reason: 'pos-api keeps the order chosen');
    final after = await lots.openSequence();
    expect(after.first, startsWith('ล็อต $_lot '));
    await shell.closeDialog();

    // Act: emptied, then deleted
    await lots.setOnHand(_lot, 0);
    expect(products.stockTotal(10, unit), findsOneWidget);
    await lots.deleteLot(_lot);

    // Assert
    expect(lots.lotRow(_lot), findsNothing);
    expect(products.stockTotal(10, unit), findsOneWidget);
    expect([for (final r in await stockRowsOf(_product)) r.lotNumber],
        [stocked.lot]);
  }, timeout: e2eTestTimeout);
}

/// Launches the app signed in as admin.
Future<ShellRobot> _signedInShell(WidgetTester tester) async {
  await launchApp(tester, keepSession: true);
  await continueSignedIn(tester);
  return ShellRobot(tester);
}

/// Two years from today, as the lot form takes it: DD/MM/YYYY.
String _expiryInTwoYears() {
  final now = DateTime.now();
  final day = DateTime(now.year + 2, now.month, now.day);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(day.day)}/${two(day.month)}/${day.year}';
}

/// The server's stock row of the run's product under lot [lot].
Future<ProductStock> _row(String lot) async =>
    (await stockRowsOf(_product)).singleWhere((r) => r.lotNumber == lot);

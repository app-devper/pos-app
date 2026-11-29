// The stock count form on the form kit: digits-only counts, an error on the
// row that is wrong, and the form's width and keyboard behaviour.

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_manage_page.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_manage_view_model.dart';
import '../../support/form_harness.dart';
import '../stock_count/manage/stock_count_manage_view_model_test.dart'
    as counts;

const _countField = 'นับได้';

late counts.FakeStockCountRepository _repo;

Future<void> _pumpCreate(WidgetTester tester, {double textScale = 1}) async {
  _repo = counts.FakeStockCountRepository();
  final viewModel = StockCountManageViewModel(
    stockCountRepo: _repo,
    productRepo: counts.FakeProductRepository(),
  )
    ..addItem(counts.buildItem(productId: 'p1'))
    ..addItem(counts.buildItem(productId: 'p2'));
  sl.registerFactory(() => viewModel);
  await tester.pumpWidget(
      formPageApp(const StockCountManagePage(), textScale: textScale));
  await settleForm(tester);
}

Finder _countFieldAt(int row) => formField(_countField).at(row);

String? _errorOf(WidgetTester tester, int row) =>
    tester.widget<TextField>(_countFieldAt(row)).decoration?.errorText;

void main() {
  tearDown(() async => sl.reset());

  testWidgets('a count field takes digits only', (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pumpCreate(tester);

    // Act
    await tester.enterText(_countFieldAt(0), 'a1b2-3.');
    await tester.pump();

    // Assert
    expect(tester.widget<TextField>(_countFieldAt(0)).controller!.text, '123');
  });

  testWidgets('a blank count is an error on that row only, and nothing saves',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pumpCreate(tester);
    await tester.enterText(_countFieldAt(1), '');
    await tester.pump();

    // Act
    await tapFormAction(tester, 'บันทึก');

    // Assert
    expect(_errorOf(tester, 1), 'กรุณากรอกจำนวนที่นับ');
    expect(_errorOf(tester, 0), isNull);
    expect(_repo.createCalls, 0);
  });

  testWidgets('valid counts save', (tester) async {
    // Arrange
    useViewport(tester, const Size(800, 1200));
    await _pumpCreate(tester);

    // Act
    await tapFormAction(tester, 'บันทึก');

    // Assert
    expect(_repo.createCalls, 1);
  });

  testWidgets('the form does not overflow on a phone with the keyboard up',
      (tester) async {
    // Arrange
    useKeyboardPhone(tester);

    // Act
    await _pumpCreate(tester, textScale: 1.3);

    // Assert
    expect(tester.takeException(), isNull);
    await tester.enterText(_countFieldAt(0), '5');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a wide screen the form is at most 640 px wide',
      (tester) async {
    // Arrange
    useViewport(tester, const Size(1400, 900));

    // Act
    await _pumpCreate(tester);

    // Assert
    expect(tester.getSize(_countFieldAt(0)).width, lessThanOrEqualTo(640));
    expect(tester.getSize(formField('หมายเหตุ')).width, lessThanOrEqualTo(640));
  });
}

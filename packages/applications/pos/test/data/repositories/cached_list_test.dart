import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/data/repositories/cached_list.dart';

void main() {
  test('a write during a read leaves the list stale: the read may predate it',
      () async {
    // Arrange
    final list = CachedList<int>();
    final answer = Completer<List<int>>();

    // Act
    final reading = list.refresh(() => answer.future);
    list.invalidate();
    answer.complete([10]);
    await reading;

    // Assert
    expect(list.items, [10]);
    expect(list.needsRefresh, isTrue);
  });

  test('an edit patched in during a read leaves the list stale', () async {
    final list = CachedList<int>();
    final answer = Completer<List<int>>();

    final reading = list.refresh(() => answer.future);
    list.touch();
    answer.complete([10]);
    await reading;

    expect(list.needsRefresh, isTrue);
  });

  test('a read nothing was written during is current', () async {
    final list = CachedList<int>()..invalidate();

    final items = await list.refresh(() async => [1, 2]);

    expect(items, [1, 2]);
    expect(list.needsRefresh, isFalse);
  });

  test('a read that began before a write cannot replace one begun after it',
      () async {
    // Arrange
    final list = CachedList<int>();
    final older = Completer<List<int>>();
    final newer = Completer<List<int>>();
    final first = list.refresh(() => older.future);
    list.invalidate();
    final second = list.refresh(() => newer.future);

    // Act
    newer.complete([9]);
    await second;
    older.complete([10]);
    final late = await first;

    // Assert
    expect(list.items, [9]);
    expect(late, [9], reason: 'the caller gets the newer list too');
    expect(list.needsRefresh, isFalse);
  });

  test('a failed read changes nothing', () async {
    final list = CachedList<int>()..fill([1]);

    await expectLater(
        list.refresh(() async => throw Exception('offline')), throwsException);

    expect(list.items, [1]);
    expect(list.needsRefresh, isFalse);
  });
}

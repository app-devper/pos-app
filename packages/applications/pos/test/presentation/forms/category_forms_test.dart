import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_system/design_system.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/param.dart';
import 'package:pos/domain/repositories/category_repository.dart';
import 'package:pos/presentation/category/add/category_add_page.dart';
import 'package:pos/presentation/category/add/category_add_view_model.dart';
import 'package:pos/presentation/category/edit/category_edit_page.dart';
import 'package:pos/presentation/category/edit/category_edit_view_model.dart';

import '../../support/form_harness.dart';

/// Remembers what the category forms send.
class RecordingCategories implements CategoryRepository {
  final created = <CategoryParam>[];
  final updated = <CategoryParam>[];

  @override
  Future<Category> createCategory(CategoryParam param) async {
    created.add(param);
    return _category;
  }

  @override
  Future<Category> getCategoryById(String categoryId) async => _category;

  @override
  Future<Category> updateCategoryById(
      String categoryId, CategoryParam param) async {
    updated.add(param);
    return _category;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _category = Category(
  id: '1',
  name: 'ยาแก้ปวด',
  value: 'PAIN',
  description: '',
  isDefault: false,
  requireCustomerOrder: false,
);

void _expectNarrow(WidgetTester tester) {
  final widths = find
      .byType(AppFormSection)
      .evaluate()
      .map((e) => tester.getSize(find.byWidget(e.widget)).width);
  expect(widths, isNotEmpty);
  expect(widths.every((w) => w <= 640), isTrue, reason: '$widths');
}

void main() {
  late RecordingCategories repo;

  setUp(() {
    repo = RecordingCategories();
    sl.registerFactory(() => CategoryAddViewModel(categoryRepo: repo));
    sl.registerFactory(() => CategoryEditViewModel(categoryRepo: repo));
  });

  tearDown(() async => sl.reset());

  group('CategoryAddPage', () {
    Future<void> pump(WidgetTester tester,
        {Size size = const Size(800, 1200)}) async {
      useViewport(tester, size);
      await tester.pumpWidget(formApp(const CategoryAddPage()));
      await settleForm(tester);
    }

    testWidgets('the fields are labelled in Thai', (tester) async {
      await pump(tester);

      for (final label in ['ชื่อประเภท*', 'รหัส*', 'คำอธิบาย']) {
        expect(formField(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('blank name and code are refused at the field', (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อประเภท*', '  ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อประเภท'), findsOneWidget);
      expect(find.text('กรุณากรอกรหัส'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('the text is trimmed before it is sent', (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อประเภท*', ' ยาน้ำ ');
      await enterField(tester, 'รหัส*', ' SYR ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(repo.created.single.name, 'ยาน้ำ');
      expect(repo.created.single.value, 'SYR');
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await tester.pumpWidget(formApp(const CategoryAddPage(), textScale: 1.3));
      await settleForm(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      await pump(tester, size: const Size(1400, 900));

      _expectNarrow(tester);
    });
  });

  group('CategoryEditPage', () {
    Future<void> pump(WidgetTester tester,
        {Size size = const Size(800, 1200)}) async {
      useViewport(tester, size);
      await tester.pumpWidget(formApp(CategoryEditPage(category: _category)));
      await settleForm(tester);
    }

    testWidgets('a cleared name or code is refused at the field',
        (tester) async {
      await pump(tester);

      await enterField(tester, 'ชื่อประเภท*', '');
      await enterField(tester, 'รหัส*', ' ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(find.text('กรุณากรอกชื่อประเภท'), findsOneWidget);
      expect(find.text('กรุณากรอกรหัส'), findsOneWidget);
      expect(repo.updated, isEmpty);
    });

    testWidgets('opens filled in and sends the trimmed edit', (tester) async {
      await pump(tester);
      expect(tester.widget<TextField>(formField('รหัส*')).controller!.text,
          'PAIN');

      await enterField(tester, 'ชื่อประเภท*', '  ยาลดไข้ ');
      await tapFormAction(tester, 'ยืนยัน');

      expect(repo.updated.single.name, 'ยาลดไข้');
    });

    testWidgets('delete is a text button at the end, not a trash icon',
        (tester) async {
      await pump(tester);

      expect(find.widgetWithText(TextButton, 'ลบหมวดหมู่'), findsOneWidget);
      expect(find.byIcon(Icons.delete), findsNothing);
    });

    testWidgets('does not overflow with a keyboard up and large text',
        (tester) async {
      useKeyboardPhone(tester);
      await tester.pumpWidget(
          formApp(CategoryEditPage(category: _category), textScale: 1.3));
      await settleForm(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('is at most 640 px wide on a wide screen', (tester) async {
      await pump(tester, size: const Size(1400, 900));

      _expectNarrow(tester);
    });
  });
}

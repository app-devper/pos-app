// The form sweep's guard: a form file keeps its spacing on AppSpacing tokens
// and its fields on the kit's one field style. A raw gap or a hand-made
// decoration drifts from the look and from the dark theme.
//
// `formFiles` lists every form page and form dialog. A file that holds a
// text field or a dropdown but is in neither list fails the discovery test,
// so a new form cannot slip past the guard.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _pos = 'lib/presentation';
const _um = '../../features/um/lib/presentation';

/// The form pages and form dialogs, relative to their `presentation` folder.
const formFiles = <String>[
  '$_pos/category/add/category_add_page.dart',
  '$_pos/category/edit/category_edit_page.dart',
  '$_pos/core/core_widget.dart',
  '$_pos/core/date_form_field.dart',
  '$_pos/core/order_item_widget.dart',
  '$_pos/customer/core/customer_form_fields.dart',
  '$_pos/home/main/compliance_dialog.dart',
  '$_pos/order/detail/bill_customer_dialog.dart',
  '$_pos/order/return/product_return_widget.dart',
  '$_pos/product/add/product_add_page.dart',
  '$_pos/product/edit/product_edit_page.dart',
  '$_pos/product/lot_edit/product_lot_edit_page.dart',
  '$_pos/product/price/product_price_widget.dart',
  '$_pos/product/stock/product_stock_widget.dart',
  '$_pos/product/stock/stock_adjustment_widget.dart',
  '$_pos/product/unit/product_unit_widget.dart',
  '$_pos/receive/manage/receive_item_dialog.dart',
  '$_pos/receive/manage/receive_manage_page.dart',
  '$_pos/stock_count/manage/stock_count_manage_page.dart',
  '$_pos/supplier/add/supplier_add_page.dart',
  '$_pos/supplier/edit/supplier_edit_page.dart',
  '$_pos/supplier/info/supplier_info_page.dart',
  '$_um/core/widget/account_panel.dart',
  '$_um/core/widget/build_add_user.dart',
  '$_um/core/widget/build_login.dart',
  '$_um/core/widget/build_set_password.dart',
  '$_um/core/widget/build_user.dart',
  '$_um/core/widget/build_widget.dart',
];

/// Files that hold a field but are not forms, each with the reason. A search
/// box is a list filter with its own look; it is not an input of a form.
const notForms = <String, String>{
  '$_pos/customer/main/customer_list_header.dart': 'search box of a list',
  '$_pos/core/readable_option.dart': 'builds a dropdown item, not a field',
  '$_pos/home/main/customer_search.dart': 'search box of a list',
  '$_pos/home/main/product_search.dart': 'search box of a list',
  '$_pos/product/main/products_widget.dart': 'search box of a list',
  '$_pos/receive/main/receives_widget.dart': 'search box of a list',
  '$_pos/receive/manage/receive_supplier_picker.dart':
      'a picker list with a search box',
  '$_pos/stock_count/manage/stock_count_item_picker_widget.dart':
      'a picker list with a search box',
};

/// A raw number the guard accepts, as `file::source text`, with the reason.
/// Empty on purpose: a real exception is named here, not tolerated.
const allowedRawNumbers = <String, String>{};

/// A decoration the guard accepts, as `file::source text`, with the reason.
const allowedDecorations = <String, String>{};

const _decorationBuilders = {'appFieldDecoration', 'buildInputDecoration'};
final _fieldWidget = RegExp(
    r'TextFormField|TextField\b|DropdownInput|DropdownButtonFormField|InputDecoration');

/// The file's code, with `//` comments blanked so prose is not scanned.
String _read(String path) => File(path)
    .readAsLinesSync()
    .map((l) => l.replaceFirst(RegExp(r'//.*'), ''))
    .join('\n');

/// The text between the parentheses opened at [open], and where they close.
(String, int) _balanced(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source[i] == '(') depth++;
    if (source[i] == ')' && --depth == 0) {
      return (source.substring(open + 1, i), i);
    }
  }
  return (source.substring(open + 1), source.length);
}

/// Top-level `name: value` arguments of a call's argument text.
Map<String, String> _namedArgs(String args) {
  final found = <String, String>{};
  var depth = 0;
  var start = 0;
  void take(int end) {
    final part = args.substring(start, end).trim();
    final colon = part.indexOf(':');
    if (colon > 0 && RegExp(r'^\w+$').hasMatch(part.substring(0, colon))) {
      found[part.substring(0, colon)] = part.substring(colon + 1).trim();
    }
  }

  for (var i = 0; i < args.length; i++) {
    final c = args[i];
    if ('([{'.contains(c)) depth++;
    if (')]}'.contains(c)) depth--;
    if (c == ',' && depth == 0) {
      take(i);
      start = i + 1;
    }
  }
  take(args.length);
  return found;
}

bool _rawNumber(String value) {
  final number = double.tryParse(value);
  return number != null && number != 0;
}

String _line(String source, int index) =>
    '${source.substring(0, index).split('\n').length}';

List<String> _rawSpacing(String path) {
  final source = _read(path);
  final found = <String>[];
  void flag(int at, String text) {
    final key = '$path::$text';
    if (!allowedRawNumbers.containsKey(key)) {
      found.add('$path:${_line(source, at)}: $text');
    }
  }

  for (final m in RegExp(r'SizedBox\(').allMatches(source)) {
    final (args, _) = _balanced(source, m.end - 1);
    for (final name in ['height', 'width']) {
      final value = _namedArgs(args)[name];
      if (value != null && _rawNumber(value)) flag(m.start, 'SizedBox($name: $value)');
    }
  }
  for (final m in RegExp(r'EdgeInsets\w*\.\w+\(').allMatches(source)) {
    final (args, _) = _balanced(source, m.end - 1);
    final withoutTokens = args.replaceAll(RegExp(r'AppSpacing\.\w+'), '');
    final raw = RegExp(r'(?<![\w.])\d+(\.\d+)?')
        .allMatches(withoutTokens)
        .map((n) => n.group(0)!)
        .where(_rawNumber);
    if (raw.isNotEmpty) flag(m.start, '${m.group(0)}$args)');
  }
  return found;
}

List<String> _strayDecorations(String path) {
  final source = _read(path);
  final found = <String>[];
  void flag(int at, String text) {
    if (!allowedDecorations.containsKey('$path::$text')) {
      found.add('$path:${_line(source, at)}: $text');
    }
  }

  for (final m
      in RegExp(r'(?<![A-Za-z])decoration:\s*([A-Za-z_]\w*)').allMatches(source)) {
    final name = m.group(1)!;
    final isOtherDecoration = name.startsWith('TextDecoration') ||
        name.endsWith('BoxDecoration') ||
        name.endsWith('ShapeDecoration');
    if (!_decorationBuilders.contains(name) && !isOtherDecoration) {
      flag(m.start, 'decoration: $name');
    }
  }
  for (final m in RegExp(r'\b(InputDecoration|OutlineInputBorder|UnderlineInputBorder)\(')
      .allMatches(source)) {
    flag(m.start, '${m.group(1)}(');
  }
  return found;
}

void main() {
  test('every listed form file exists', () {
    final missing = formFiles.where((f) => !File(f).existsSync());
    expect(missing, isEmpty);
  });

  test('every file with a field is a listed form or a stated exception', () {
    final known = {...formFiles, ...notForms.keys};
    final unlisted = <String>[];
    for (final root in [_pos, _um]) {
      for (final file in Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        if (_fieldWidget.hasMatch(file.readAsStringSync()) &&
            !known.contains(file.path)) {
          unlisted.add(file.path);
        }
      }
    }
    expect(unlisted, isEmpty,
        reason: 'add each to formFiles, or to notForms with a reason');
  });

  test('a not-a-form entry says why', () {
    expect(notForms.values.where((r) => r.trim().isEmpty), isEmpty);
    expect(allowedRawNumbers.values.where((r) => r.trim().isEmpty), isEmpty);
    expect(allowedDecorations.values.where((r) => r.trim().isEmpty), isEmpty);
  });

  test('form files use AppSpacing, not a raw gap or padding', () {
    final found = [for (final f in formFiles) ..._rawSpacing(f)];
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('form files decorate fields with the kit, not by hand', () {
    final found = [for (final f in formFiles) ..._strayDecorations(f)];
    expect(found, isEmpty, reason: found.join('\n'));
  });

  group('the guard itself', () {
    test('sees a raw SizedBox, EdgeInsets and decoration', () {
      final dir = Directory.systemTemp.createTempSync('guard');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/bad.dart')
        ..writeAsStringSync('''
const a = SizedBox(height: 12);
const b = SizedBox(width: 0, height: AppSpacing.md);
const c = EdgeInsets.fromLTRB(8, 0, AppSpacing.sm, 0);
const d = EdgeInsets.zero;
final e = TextField(decoration: InputDecoration(labelText: 'x'));
final f = TextField(decoration: appFieldDecoration(context, label: 'x'));
''');

      final spacing = _rawSpacing(file.path);
      final decorations = _strayDecorations(file.path);

      expect(spacing, hasLength(2));
      expect(decorations, hasLength(2));
    });
  });
}

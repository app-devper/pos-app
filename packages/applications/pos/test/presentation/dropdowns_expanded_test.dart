// Every form dropdown in the app is expanded: an unexpanded one draws its
// chosen option at its natural width, which overflows the field at a large
// text size (the layout sweep found it on the product form).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// How far after `DropdownButtonFormField<` its `isExpanded:` may stand.
const _window = 12;

void main() {
  test('every DropdownButtonFormField sets isExpanded', () {
    final missing = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('DropdownButtonFormField<')) continue;
        final end = (i + _window).clamp(0, lines.length);
        final expanded =
            lines.sublist(i, end).any((l) => l.contains('isExpanded: true'));
        if (!expanded) missing.add('${file.path}:${i + 1}');
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}

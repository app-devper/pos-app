// The redesign's rule: colours and corner radii come from the design
// system's tokens. A raw Material colour, a hex colour or a numeric radius
// in the app drifts from the look, and from the dark theme.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _rules = <String, RegExp>{
  'a raw Material colour (use AppColors or CustomColor)': RegExp(
      r'(?<![A-Za-z])Colors\.(red|green|orange|blue|purple|grey|blueGrey)\b'),
  'a hex colour (use a token)': RegExp(r'\bColor\(0x'),
  'a numeric radius (use AppRadius)':
      RegExp(r'BorderRadius\.circular\(\s*[0-9]'),
};

void main() {
  for (final MapEntry(key: rule, value: pattern) in _rules.entries) {
    test('no $rule in lib/presentation', () {
      final found = <String>[];
      final files = Directory('lib/presentation')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in files) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (pattern.hasMatch(lines[i])) {
            found.add('${file.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
      expect(found, isEmpty, reason: found.join('\n'));
    });
  }
}

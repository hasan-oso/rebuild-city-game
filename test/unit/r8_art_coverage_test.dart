// R8: every building type of every city has its own sprite for every level tier (no alias, no fallback to a lower
// level, no placeholder), registered in a sprite manifest, with a real file. A future city cannot ship without art.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = <String, Map<String, dynamic>>{};
  for (final f in ['customers.json', 'customers_r5.json']) {
    final j = json.decode(File('assets/sprites/$f').readAsStringSync()) as Map<String, dynamic>;
    (j['sprites'] as Map<String, dynamic>).forEach((k, v) => manifest[k] = v as Map<String, dynamic>);
  }
  final cities = Directory('assets/config')
      .listSync()
      .whereType<File>()
      .where((f) => RegExp(r'city\d+\.json$').hasMatch(f.path))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  test('there are city configs to check', () => expect(cities.length, greaterThanOrEqualTo(5)));

  for (final c in cities) {
    final name = c.uri.pathSegments.last;
    test('$name: every building type x level has its own sprite file', () {
      final j = json.decode(c.readAsStringSync()) as Map<String, dynamic>;
      final problems = <String>[];
      for (final b in j['buildings'] as List) {
        final id = b['id'] as String;
        if (b['sprite'] != null && b['sprite'] != id) problems.add('$id: uses the art of "${b['sprite']}" (alias)');
        final levels = (b['levels'] as List).length;
        for (var l = 1; l <= levels; l++) {
          final key = 'b_${id}_$l';
          final entry = manifest[key];
          if (entry == null) {
            problems.add('$key: not in a sprite manifest');
            continue;
          }
          final file = File('assets/sprites/${entry['file']}');
          if (!file.existsSync() || file.lengthSync() < 2000) problems.add('$key: file missing or placeholder-sized');
        }
      }
      expect(problems, isEmpty);
    });
  }
}

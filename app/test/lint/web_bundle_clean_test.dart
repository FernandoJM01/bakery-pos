import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Web Bundle Cleanliness Check', () {
    test(
      'pubspec does not depend on dargon2_flutter or dargon2_flutter_web',
      () {
        final pubspec = File('pubspec.yaml').readAsStringSync();
        expect(pubspec.contains('dargon2_flutter:'), isFalse);
        expect(pubspec.contains('dargon2_flutter_web:'), isFalse);

        final lockFile = File('pubspec.lock').readAsStringSync();
        expect(lockFile.contains('dargon2_flutter_web'), isFalse);
      },
    );

    // The back office is built for the web, where the till's database
    // (sqlite through dart:ffi) can't compile: nothing it imports may reach
    // it (M28 broke the build this way through the ticket's documents).
    test('the back office never imports the till database', () {
      final seen = <String>{};
      final chain = <String, String>{};
      final todo = ['lib/main_backoffice.dart'];
      final import = RegExp(r"^import '([^']+)';", multiLine: true);
      while (todo.isNotEmpty) {
        final file = todo.removeLast();
        if (!seen.add(file)) continue;
        for (final m in import.allMatches(File(file).readAsStringSync())) {
          final uri = m.group(1)!;
          String? next;
          if (uri.startsWith('package:bakery_pos/')) {
            next = 'lib/${uri.substring('package:bakery_pos/'.length)}';
          } else if (!uri.contains(':')) {
            next = File(file).parent.uri.resolve(uri).toFilePath();
            next = next.substring(next.indexOf('lib/'));
          }
          if (next != null && !seen.contains(next)) {
            chain.putIfAbsent(next, () => file);
            todo.add(next);
          }
        }
      }
      const banned = 'lib/core/storage/local_database.dart';
      final path = <String>[];
      for (
        String? f = banned;
        f != null && seen.contains(banned);
        f = chain[f]
      ) {
        path.add(f);
      }
      expect(path, isEmpty, reason: path.reversed.join(' -> '));
    });
  });
}

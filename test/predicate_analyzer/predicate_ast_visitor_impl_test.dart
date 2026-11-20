import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:test/test.dart';
import 'package:path/path.dart';

void main() {
  test('entry point to do breakpoints', () async {
    final filePath = normalize(File('../test.dart').absolute.path);

    final result = await resolveFile(path: filePath);
    print(result.toString());
  });
}

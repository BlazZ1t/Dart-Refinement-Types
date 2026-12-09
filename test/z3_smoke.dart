import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final executable = Platform.environment['Z3_PATH'] ?? '/opt/homebrew/bin/z3';
  final process = await Process.start(executable, ['-smt2', '-in', '-T:2']);

  final output = process.stdout.transform(utf8.decoder).join();
  final errors = process.stderr.transform(utf8.decoder).join();

  process.stdin.writeln('''
(declare-const x Int)
(assert (> x 0))
(assert (<= x 0))
(check-sat)
''');
  await process.stdin.close();

  final status = await process.exitCode;
  final answer = (await output).trim();
  final errorText = (await errors).trim();

  if (status != 0 || !const {'sat', 'unsat', 'unknown'}.contains(answer)) {
    throw StateError('Z3 exited with code $status.\n$answer\n$errorText');
  }

  print(answer);
}

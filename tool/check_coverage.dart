// Fails when test coverage drops below a minimum (Step 6).
//
// Usage (after `flutter test --coverage`):
//   dart run tool/check_coverage.dart 85
//
// coverage/lcov.info lists, for every file in lib/, how many lines can run
// (LF) and how many the tests ran (LH). This adds them up and prints the
// five least-covered files, so it is clear where tests are missing.
import 'dart:io';

void main(List<String> args) {
  final minimum = args.isEmpty ? 85.0 : double.parse(args.first);
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln('coverage/lcov.info not found: run flutter test --coverage');
    exit(2);
  }

  final files = <String, (int, int)>{};
  String? current;
  var found = 0;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3);
      found = 0;
    } else if (line.startsWith('LF:')) {
      found = int.parse(line.substring(3));
    } else if (line.startsWith('LH:') && current != null) {
      files[current] = (found, int.parse(line.substring(3)));
    }
  }

  final total = files.values.fold(0, (sum, f) => sum + f.$1);
  final hit = files.values.fold(0, (sum, f) => sum + f.$2);
  final percent = total == 0 ? 0.0 : 100 * hit / total;

  final lowest = files.entries.where((e) => e.value.$1 > 0).toList()
    ..sort(
      (a, b) => (a.value.$2 / a.value.$1).compareTo(b.value.$2 / b.value.$1),
    );
  stdout.writeln('Least covered files:');
  for (final e in lowest.take(5)) {
    final p = 100 * e.value.$2 / e.value.$1;
    stdout.writeln('  ${p.toStringAsFixed(1).padLeft(5)}%  ${e.key}');
  }
  stdout.writeln(
    'Line coverage: ${percent.toStringAsFixed(1)}% ($hit of $total lines), '
    'minimum ${minimum.toStringAsFixed(0)}%',
  );
  if (percent < minimum) {
    stderr.writeln('Coverage is below the minimum. Add tests for new code.');
    exit(1);
  }
}

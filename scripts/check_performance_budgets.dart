import 'dart:io';

void main() {
  final budgets = <String, int>{
    'build/web/main.dart.js': 900 * 1024,
    'build/web/flutter.js': 150 * 1024,
  };

  final failures = <String>[];
  for (final entry in budgets.entries) {
    final file = File(entry.key);
    if (!file.existsSync()) {
      failures.add('${entry.key} missing (build step may have failed).');
      continue;
    }
    final size = file.lengthSync();
    if (size > entry.value) {
      failures.add(
        '${entry.key} is ${_kb(size)}KB, exceeds budget ${_kb(entry.value)}KB.',
      );
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('Performance budget check failed:');
    for (final failure in failures) {
      stderr.writeln('- $failure');
    }
    exit(1);
  }

  stdout.writeln('Performance budgets passed.');
}

String _kb(int bytes) => (bytes / 1024).toStringAsFixed(1);

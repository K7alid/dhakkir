import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the layers of docs/ARCHITECTURE.md honest.
void main() {
  /// Features that stand alone. The others compose them.
  const base = {'adhkar', 'reminders'};

  final imports = <(String, String)>[
    for (final f in Directory('lib').listSync(recursive: true))
      if (f is File && f.path.endsWith('.dart'))
        for (final m in RegExp(
          r"^(?:import|export) '([^']+)'",
          multiLine: true,
        ).allMatches(f.readAsStringSync()))
          (f.path.replaceAll(r'\', '/').substring(4), m[1]!),
  ];

  List<String> offenders(bool Function(List<String> from, String to) broken) =>
      [
        for (final (from, to) in imports)
          if (broken(from.split('/'), to.replaceFirst('package:dhakkir/', '')))
            '$from -> $to',
      ];

  test('everything uses package imports', () {
    expect(
      offenders((_, to) => !to.contains(':') && to.startsWith('.')),
      isEmpty,
    );
  });

  test('core knows no feature and no app', () {
    expect(
      offenders(
        (from, to) =>
            from.first == 'core' &&
            (to.startsWith('features/') || to.startsWith('app/')),
      ),
      isEmpty,
    );
  });

  test('features do not reach up into app', () {
    expect(
      offenders(
        (from, to) => from.first == 'features' && to.startsWith('app/'),
      ),
      isEmpty,
    );
  });

  test('domain is pure', () {
    expect(
      offenders(
        (from, to) =>
            from.contains('domain') &&
            (to.contains('/data/') ||
                to.contains('/presentation/') ||
                (to.startsWith('package:') &&
                    to != 'package:flutter/foundation.dart')),
      ),
      isEmpty,
    );
  });

  test('data and presentation do not know each other', () {
    expect(
      offenders(
        (from, to) =>
            (from.contains('presentation') && to.contains('/data/')) ||
            (from.contains('data') && to.contains('/presentation/')),
      ),
      isEmpty,
    );
  });

  test('base features do not know other features', () {
    expect(
      offenders(
        (from, to) =>
            from.first == 'features' &&
            base.contains(from[1]) &&
            to.startsWith('features/') &&
            !to.startsWith('features/${from[1]}/'),
      ),
      isEmpty,
    );
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guarda automatizada do Design System estilo Uber Base.
///
/// Garante que cores literais, gradientes, sombras avulsas, ícones fora de
/// `AppIcons` e raios numéricos soltos não voltem a aparecer em `lib/`.
void main() {
  final libDir = Directory('lib');

  List<File> dartFiles() =>
      libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  String normalize(String path) => path.replaceAll('\\', '/');

  List<String> findViolations(
    RegExp pattern, {
    Set<String> allowedPaths = const {},
    Set<String> allowedDirPrefixes = const {},
  }) {
    final violations = <String>[];
    for (final file in dartFiles()) {
      final path = normalize(file.path);
      if (allowedPaths.contains(path)) continue;
      if (allowedDirPrefixes.any(path.startsWith)) continue;

      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//') || trimmed.startsWith('///')) continue;
        if (pattern.hasMatch(line)) {
          violations.add('$path:${i + 1}: ${line.trim()}');
        }
      }
    }
    return violations;
  }

  test('proibe cores literais (Color(0x / ARGB / RGBO / pair(0x)', () {
    final violations = findViolations(
      RegExp(r'Color\(0x|Color\.fromARGB|Color\.fromRGBO|\bpair\(0x'),
      allowedPaths: {
        'lib/app/core/theme/app_palette.dart',
        // Máscara de alfa 0xFF000000 usada em AppColorTokens.parseEntityHex.
        'lib/app/core/theme/app_color_tokens.dart',
      },
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe uso direto de Colors.* fora de lib/app/core/theme/', () {
    final violations = findViolations(
      RegExp(r'\bColors\.[a-zA-Z]'),
      allowedDirPrefixes: {'lib/app/core/theme/'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe uso direto do alias legado AppColors.*', () {
    final violations = findViolations(
      RegExp(r'\bAppColors\.'),
      allowedDirPrefixes: {'lib/app/core/theme/'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe gradientes na UI padrao', () {
    final violations = findViolations(
      RegExp(r'\b(LinearGradient|RadialGradient|SweepGradient)\b'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe BoxShadow() solto fora de lib/app/core/theme/', () {
    final violations = findViolations(
      RegExp(r'\bBoxShadow\('),
      allowedDirPrefixes: {'lib/app/core/theme/'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe Icons.*, Symbols.* e CupertinoIcons.* fora de app_icons.dart', () {
    final violations = findViolations(
      RegExp(r'\b(Icons|Symbols|CupertinoIcons)\.[a-zA-Z]'),
      allowedPaths: {'lib/app/core/theme/app_icons.dart'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe BorderRadius.circular com numero literal fora de app_radius.dart', () {
    final violations = findViolations(
      RegExp(r'BorderRadius\.circular\(\s*\d'),
      allowedPaths: {'lib/app/core/theme/app_radius.dart'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('proibe GoogleFonts.* fora de app_typography.dart', () {
    final violations = findViolations(
      RegExp(r'\bGoogleFonts\.(?!config\b)'),
      allowedPaths: {'lib/app/core/theme/app_typography.dart'},
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}

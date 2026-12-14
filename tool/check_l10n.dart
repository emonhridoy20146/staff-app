// Fails when app_bn.arb and app_en.arb do not have the same keys
// (CLAUDE.md §2.11). Run: dart run tool/check_l10n.dart
import 'dart:convert';
import 'dart:io';

import 'l10n_glossary.dart';

void main() {
  // A key written twice in one file silently replaces the first text (jsonDecode keeps the last one).
  for (final f in ['lib/l10n/app_bn.arb', 'lib/l10n/app_en.arb']) {
    final seen = <String>{};
    final dupes = {
      for (final m in RegExp(r'^  "([^"]+)"\s*:', multiLine: true).allMatches(File(f).readAsStringSync()))
        if (!seen.add(m.group(1)!)) m.group(1)!,
    };
    if (dupes.isNotEmpty) {
      stderr.writeln('Duplicate keys in $f: ${dupes.join(', ')}');
      exitCode = 1;
    }
  }
  Set<String> keys(String f) =>
      (jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>).keys.where((k) => !k.startsWith('@')).toSet();
  final en = keys('lib/l10n/app_en.arb');
  final bn = keys('lib/l10n/app_bn.arb');
  final missingBn = en.difference(bn);
  final missingEn = bn.difference(en);
  // FR-M-152 (UX audit item 8): no English word in the Bangla UI unless the glossary allows it.
  final latin = latinOutsideGlossary(jsonDecode(File('lib/l10n/app_bn.arb').readAsStringSync()) as Map<String, dynamic>);
  if (latin.isNotEmpty) {
    stderr.writeln('English in Bangla strings, not in tool/l10n_glossary.dart (docs/10-glossary.md): ${latin.join('; ')}');
    exitCode = 1;
  }
  if (missingBn.isEmpty && missingEn.isEmpty) {
    if (exitCode != 0) return;
    stdout.writeln('l10n OK: ${en.length} keys in bn and en');
    return;
  }
  if (missingBn.isNotEmpty) stderr.writeln('Missing in app_bn.arb: ${missingBn.join(', ')}');
  if (missingEn.isNotEmpty) stderr.writeln('Missing in app_en.arb: ${missingEn.join(', ')}');
  exitCode = 1;
}

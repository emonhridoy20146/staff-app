import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/l10n_glossary.dart';

/// FR-M-152 (UX audit item 8): the Bangla UI holds no English word the glossary (docs/10-glossary.md) does not
/// allow; the HR words wait for the owner and stay as they are.
void main() {
  test('app_bn.arb: every English word is in the glossary', () {
    final bn = jsonDecode(File('lib/l10n/app_bn.arb').readAsStringSync()) as Map<String, dynamic>;
    expect(latinOutsideGlossary(bn), isEmpty);
  });

  test('the rule: a new English word fails; placeholders, ICU and the phone-settings guides do not', () {
    expect(latinOutsideGlossary({'a': 'আজকের task শেষ'}), ['a: task']);
    expect(latinOutsideGlossary({'a': '{count, select, 1{একটি} other{{count}টি}} বাকি', 'b': 'ERP-তে {amount}'}), isEmpty);
    expect(latinOutsideGlossary({'oemGuideXiaomiStep1': 'Settings → Apps → Battery saver'}), isEmpty);
    expect(latinOutsideGlossary({'@a': {'placeholders': {}}}), isEmpty);
  });

  test('the HR words waiting for the owner are allowed, not changed', () {
    for (final w in ['late', 'overtime', 'weekly', 'off', 'duty']) {
      expect(glossaryOwnerWords, contains(w));
    }
  });
}

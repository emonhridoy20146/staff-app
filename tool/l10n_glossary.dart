// The English words a Bangla string may contain (FR-M-152, UX audit item 8; docs/10-glossary.md). Any other Latin
// word in app_bn.arb fails `dart run tool/check_l10n.dart` and test/l10n_glossary_test.dart, so a new English word
// in the Bangla UI is a decision written down here, not an accident.

/// Names, abbreviations and codes that stay in Latin letters everywhere.
const glossaryNames = {
  'ERP', 'GPS', 'PIN', 'MB', 'HR', 'ID', 'OK', 'English', 'OpenStreetMap', 'Nagad', 'Precise', //
  'XXXXXXXXX', // the shape of a phone number in an error
  'demo', // the demo password on the login screen
  'Allow', // Android's own button, named as the phone shows it (tracking set-up)
  'admin', 'web', 'attendance.override', // the office web app's name and a permission key, quoted as they are
};

/// The owner's own words (owner requests; the HR terms wait for the owner's decision and are not changed by the
/// app team): see docs/10-glossary.md for where each is used.
const glossaryOwnerWords = {
  'promise', 'Promise', // FR-M-086: the Promise screen and marks
  'customer', // FR-M-085: "ফেরত পণ্যের customer"
  'late', 'duty', 'overtime', 'weekly', 'off', 'day', 'target', 'employee', 'office', 'rate', 'net', 'gross', //
  'performance', 'bonus', // HR words, pending the owner
};

/// Keys whose Bangla text quotes the phone's own English settings, which must match what the phone shows.
const glossaryExemptPrefixes = ['oemGuide'];

/// The Latin words in [bn] (key → Bangla text) that the glossary does not allow, as `key: word`.
List<String> latinOutsideGlossary(Map<String, dynamic> bn) {
  final allowed = {...glossaryNames, ...glossaryOwnerWords};
  final out = <String>[];
  for (final e in bn.entries) {
    if (e.key.startsWith('@') || e.value is! String) continue;
    if (glossaryExemptPrefixes.any(e.key.startsWith)) continue;
    // Placeholders and ICU selectors are code, not words.
    var t = e.value as String;
    for (var i = 0; i < 3; i++) {
      t = t.replaceAll(RegExp(r'\{[^{}]*\}'), '');
    }
    for (final m in RegExp(r'[A-Za-z][A-Za-z.]*[A-Za-z]|[A-Za-z]').allMatches(t)) {
      if (!allowed.contains(m.group(0))) out.add('${e.key}: ${m.group(0)}');
    }
  }
  return out;
}

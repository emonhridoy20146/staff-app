/// Local, offline customer search text (FR-CUS-002, FR-M-076). Pure, no I/O.
///
/// `customers.search_text` holds two lines:
///
///     <normalised words, single spaces>\n<the same with no spaces>
///
/// The second line lets a query typed with spaces ("01712 345678", "০১৭১২ ৩৪৫৬৭৮")
/// match a number stored without them, and a query typed without spaces match
/// a name or address with them. It is built once, when the row is written, so a
/// keystroke over ~3000 customers is only two `contains` per row and allocates
/// nothing per row. A query never holds a line break ([normalizeSearch] folds
/// all white space into single spaces), so no match can run across the two lines.
///
/// This lives in core because the drift migration that re-indexes old rows
/// (schema 19) builds the same text as the customer pull handler.
library;

/// Lower-case, Bangla digits → Latin, `- . , /` and other punctuation below
/// '0' dropped, white space folded into single spaces.
String normalizeSearch(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final d = r - 0x09E6;
    if (d >= 0 && d <= 9) {
      b.writeCharCode(0x30 + d);
    } else if (r == 0x20 || r >= 0x30) {
      b.writeCharCode(r);
    } else if (r == 0x09 || r == 0x0A || r == 0x0D) {
      b.writeCharCode(0x20);
    }
  }
  return b.toString().replaceAll(RegExp(r'[\-\.,/]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// [normalizeSearch] with the spaces removed.
String compactSearch(String s) => normalizeSearch(s).replaceAll(' ', '');

/// The stored search text of a customer: names, code, every phone number
/// (ERP and added) and address, and every invoice number of the customer's
/// plans (all kinds, open or closed).
String customerSearchText({
  required String nameBn,
  String? nameEn,
  String? code,
  Iterable<String> phones = const [],
  String? address,
  Iterable<String> invoiceNos = const [],
}) =>
    _withCompact(normalizeSearch([nameBn, nameEn ?? '', code ?? '', ...phones, address ?? '', ...invoiceNos].join(' ')));

/// [existing] search text with [extra] words added (e.g. a phone number typed
/// on this phone before the next pull rebuilds the row).
String addToSearchText(String existing, String extra) {
  final nl = existing.indexOf('\n');
  final words = nl < 0 ? existing : existing.substring(0, nl);
  return _withCompact(normalizeSearch('$words $extra'));
}

String _withCompact(String words) => '$words\n${words.replaceAll(' ', '')}';

/// What the user typed, normalised once per query (not once per row).
/// A Bangladeshi mobile number typed or pasted with the country code, the way a call log or WhatsApp shows it
/// (`+880 1712-345678`, `8801712345678`, also a part of it), as the phone stores it: `01712345678`. Numbers are
/// stored with the leading 0, so the query with `880` never matched (FR-M-115). Null when [compact] (digits
/// only, see [compactSearch]) is not such a number.
String? localMobileOf(String compact) {
  final m = RegExp(r'^880(1[3-9]\d{0,8})$').firstMatch(compact);
  return m == null ? null : '0${m.group(1)}';
}

class SearchQuery {
  SearchQuery(String typed)
      : words = normalizeSearch(typed),
        compact = compactSearch(typed),
        localMobile = localMobileOf(compactSearch(typed));

  final String words;
  final String compact;

  /// The typed number as it is stored (`01…`) when it was typed with the country code; else null.
  final String? localMobile;

  bool get isEmpty => words.isEmpty;

  /// Whether a stored search text matches; an empty query matches everything.
  bool matches(String searchText) =>
      words.isEmpty || searchText.contains(words) || searchText.contains(compact) || (localMobile != null && searchText.contains(localMobile!));
}

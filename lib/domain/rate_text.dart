import 'dart:convert';

import 'currencies.dart';

/// Where live rates come from. It is free, open source and needs no key.
const rateSite = 'frankfurter.dev';

/// Asks for what one unit of [from] is worth in [to]. It says nothing else.
Uri rateAddress(String from, String to) =>
    Uri.https('api.$rateSite', '/v2/rates', {'base': from, 'quotes': to});

/// Reads the answer to [rateAddress], and takes nothing for granted.
({double value, String day})? readRate(String text, String from, String to) {
  final answer = _decode(text);
  if (answer is! List) return null;
  for (final item in answer) {
    if (item
        case {
          'date': final String day,
          'base': final String base,
          'quote': final String quote,
          'rate': final num rate,
        }
        when base == from && quote == to) {
      final fits =
          RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(day) &&
          DateTime.tryParse(day) != null;
      final value = _rate(rate);
      return fits && value != null ? (value: value, day: day) : null;
    }
  }
  return null;
}

/// The address that a person typed for the rates of their bank, or null when
/// the app must not open it.
Uri? parseBankAddress(String text) {
  final clean = text.trim();
  if (clean.length > 500 || clean.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(clean.contains('://') ? clean : 'https://$clean');
  return uri != null && isPublicAddress(uri) ? uri.removeFragment() : null;
}

/// Whether [uri] is a site on the internet, by its name.
bool isPublicAddress(Uri uri) {
  final host = uri.host.toLowerCase();
  return uri.isScheme('https') &&
      uri.port == 443 &&
      uri.userInfo.isEmpty &&
      // A name such as `bank.lk`, and not a number.
      RegExp(r'^([a-z\d-]+\.)+[a-z][a-z\d-]+$').hasMatch(host) &&
      !RegExp(
        r'(^|\.)(localhost|local|internal|intranet|lan|home|corp|arpa|test)$',
      ).hasMatch(host);
}

/// A number in an answer, and the way to it, so that it can be found again.
class FoundRate {
  const FoundRate(this.label, this.value, this.path);

  final String label;
  final double value;

  /// Names, positions, and for an item of a list the texts that it has to
  /// have, such as `{"currencyCode": "USD"}`, or `{"0": "USD"}` in a row
  /// without names. As JSON.
  final String path;
}

/// The numbers that belong to [code] in the text of a bank. Texts that only
/// mention the currency, such as `US Dollar (USD)`, are looked at when none is
/// exactly its code.
List<FoundRate> findRates(String text, String code, String base) {
  final answer = _decode(text);
  final exact = _find(answer, code, base, _isCode);
  return exact.isNotEmpty ? exact : _find(answer, code, base, _mentions);
}

/// Whether a text is about a currency.
typedef _Test = bool Function(String text, String code);

bool _isCode(String text, String code) => text.trim().toUpperCase() == code;

bool _mentions(String text, String code) {
  if (text.length > 80) return false;
  // Only in capitals, as some codes are words too, such as TRY and ALL.
  if (text.split(RegExp('[^A-Za-z]+')).contains(code)) return true;
  final name = currencyByCode(code).name.toLowerCase();
  final clean = text.trim().toLowerCase();
  return clean == name || clean == '${name}s';
}

List<FoundRate> _find(Object? answer, String code, String base, _Test isAbout) {
  final found = <FoundRate>[];
  bool names(String text, String code) =>
      text.trim().toUpperCase().split(RegExp('[^A-Z]+')).contains(code) ||
      // `USDLKR`
      text.trim().toUpperCase() == '$code$base';

  /// All numbers below [value], once it is known to be about [code].
  void collect(Object? value, List<Object> path, List<String> words, int deep) {
    if (deep > 6 || found.length >= 40) return;
    if (value is Map) {
      for (final MapEntry(:key, value: inner) in value.entries) {
        collect(inner, [...path, '$key'], [...words, _words('$key')], deep + 1);
      }
      return;
    }
    if (value is List) {
      for (final (i, inner) in value.indexed) {
        collect(inner, [...path, i], words, deep + 1);
      }
      return;
    }
    final rate = _rate(value);
    if (rate == null) return;
    found.add(FoundRate([code, ...words].join(', '), rate, jsonEncode(path)));
  }

  void look(Object? value, List<Object> path, int deep) {
    if (deep > 8 || found.length >= 40) return;
    if (value is Map) {
      final about = value.values.any((v) => v is String && isAbout(v, code));
      if (about) return collect(value, path, [], deep);
      for (final MapEntry(:key, value: inner) in value.entries) {
        final next = [...path, '$key'];
        names('$key', code)
            ? collect(inner, next, [], deep + 1)
            : look(inner, next, deep + 1);
      }
    } else if (value is List) {
      for (final (i, inner) in value.indexed) {
        final next = [...path, _marks(inner, code, base, isAbout) ?? i];
        if (inner is List &&
            inner.any((v) => v is String && isAbout(v, code))) {
          // A row, below one with the names of the columns or not.
          final head = value.first;
          for (final (column, cell) in inner.indexed) {
            final name =
                head is List &&
                    column < head.length &&
                    head[column] is String &&
                    _rate(head[column]) == null &&
                    i > 0
                ? _words('${head[column]}')
                : 'column ${column + 1}';
            collect(cell, [...next, column], [name], deep + 2);
          }
        } else {
          look(inner, next, deep + 1);
        }
      }
    }
  }

  look(answer, [], 0);
  final seen = <String>{};
  return [
    for (final f in found)
      if (seen.add(f.path)) f,
  ];
}

/// The number at [path], or null when it is no longer there.
double? readFound(String text, String path) {
  final steps = _decode(path);
  if (steps is! List) return null;
  var at = _decode(text);
  for (final step in steps) {
    at = switch ((at, step)) {
      (final Map<String, dynamic> map, final String key) => map[key],
      (final List<dynamic> list, final int i) =>
        i >= 0 && i < list.length ? list[i] : null,
      (final List<dynamic> list, final Map<String, dynamic> marks) =>
        list.where((item) => _hasMarks(item, marks)).firstOrNull,
      _ => null,
    };
  }
  return _rate(at);
}

/// The texts by which an item of a list is found again when the bank adds
/// another currency above it.
Map<String, String>? _marks(
  Object? item,
  String code,
  String base,
  _Test isAbout,
) {
  final values = switch (item) {
    final Map<dynamic, dynamic> map => map,
    final List<dynamic> row => row.asMap(),
    _ => const <Object?, Object?>{},
  };
  final marks = {
    for (final MapEntry(:key, :value) in values.entries)
      if (value is String && (isAbout(value, code) || isAbout(value, base)))
        '$key': value,
  };
  return marks.values.any((v) => isAbout(v, code)) ? marks : null;
}

bool _hasMarks(Object? item, Map<String, dynamic> marks) =>
    marks.isNotEmpty &&
    marks.entries.every((m) {
      if (item is Map) return item[m.key] == m.value;
      final column = int.tryParse(m.key);
      return item is List &&
          column != null &&
          column >= 0 &&
          column < item.length &&
          item[column] == m.value;
    });

Object? _decode(String text) {
  try {
    return jsonDecode(text.startsWith('\uFEFF') ? text.substring(1) : text);
  } on FormatException {
    return null;
  }
}

double? _rate(Object? value) {
  final number = switch (value) {
    num() => value.toDouble(),
    String() => _number(value),
    _ => null,
  };
  return number != null && number.isFinite && number > 0 && number < 1e9
      ? number
      : null;
}

/// Reads `1,330.25`, `1.330,25`, `330,25` and `Rs. 330.25`.
double? _number(String text) {
  final digits = RegExp(
    r'^(?:[A-Za-z]{1,4}\.?|[^\w\s.,-]{1,2})?\s*(\d[\d.,\s]*)$',
  ).firstMatch(text.trim())?.group(1)?.replaceAll(RegExp(r'\s'), '');
  if (digits == null) return null;
  final comma = digits.lastIndexOf(',');
  final point = digits.lastIndexOf('.');
  final String plain;
  if (comma >= 0 && point >= 0) {
    // The last one is for the decimals.
    plain = comma > point
        ? digits.replaceAll('.', '').replaceAll(',', '.')
        : digits.replaceAll(',', '');
  } else if (RegExp(r'^[1-9]\d{0,2}(,\d{3})+$').hasMatch(digits) ||
      RegExp(r'^[1-9]\d{0,2}(\.\d{3}){2,}$').hasMatch(digits)) {
    plain = digits.replaceAll(RegExp('[.,]'), '');
  } else {
    plain = digits.replaceAll(',', '.');
  }
  return double.tryParse(plain);
}

/// `buyingRate` and `buying_rate` as `buying rate`.
String _words(String key) => key
    .replaceAllMapped(RegExp('([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .replaceAll(RegExp(r'[_\-\s]+'), ' ')
    .trim()
    .toLowerCase();

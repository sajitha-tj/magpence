import 'dart:math' as math;

import 'currencies.dart';

/// Amounts are whole numbers of thousandths of the currency unit, so 12.50 is
/// 12500. No currency has more than three decimal places, which means the
/// currency can be changed without touching any stored amount, and totals
/// never drift by rounding.
const int unitScale = 1000;

/// The largest amount one record can hold. It keeps totals well inside the
/// range of a 64-bit integer.
const int maxAmount = 999999999999 * unitScale;

/// Rounds [value] to the decimal places of [currency] and stores it as an
/// amount.
int amountFrom(double value, Currency currency) {
  final places = math.pow(10, currency.decimals).toInt();
  // The nudge corrects values such as 1.005, which a double holds as 1.00499…
  final nudged = value * places * (1 + 1e-15);
  return nudged.round() * (unitScale ~/ places);
}

/// Reads an amount typed by hand, such as `-1,250.75`. Returns null when the
/// text is not a number.
int? parseAmount(String text, Currency currency) {
  final clean = text.replaceAll(RegExp(r'[,\s]'), '').replaceAll('−', '-');
  if (!RegExp(r'^-?(\d+\.?\d*|\.\d+)$').hasMatch(clean)) return null;
  final value = double.tryParse(clean);
  if (value == null || value.abs() > maxAmount) return null;
  final amount = amountFrom(value, currency);
  return amount.abs() > maxAmount ? null : amount;
}

/// `1,250` or `1,250.50`: decimals appear only when there are some.
String formatNumber(int amount, Currency currency) {
  final places = math.pow(10, currency.decimals).toInt();
  final minor = (amount.abs() / (unitScale ~/ places)).round();
  final fraction = minor % places;
  final grouped = _group((minor ~/ places).toString());
  final sign = amount < 0 && minor != 0 ? '−' : '';
  if (fraction == 0) return '$sign$grouped';
  return '$sign$grouped.${fraction.toString().padLeft(currency.decimals, '0')}';
}

/// `Rs 1,250` or `−$12.50`.
String formatMoney(int amount, Currency currency) {
  final number = formatNumber(amount.abs(), currency);
  final sign = amount < 0 && number != '0' ? '−' : '';
  return '$sign${_withSymbol(number, currency)}';
}

/// A number while it is being typed, exactly as far as it has got, so that
/// `1250.` shows as `Rs 1,250.` and `1250.0` as `Rs 1,250.0`.
String formatTyped(String digits, Currency currency) {
  final point = digits.indexOf('.');
  final whole = point < 0 ? digits : digits.substring(0, point);
  final rest = point < 0 ? '' : digits.substring(point);
  return _withSymbol('${_group(whole.isEmpty ? '0' : whole)}$rest', currency);
}

String _withSymbol(String number, Currency currency) {
  final gap = RegExp(r'[A-Za-z.]$').hasMatch(currency.symbol) ? ' ' : '';
  return '${currency.symbol}$gap$number';
}

String _group(String whole) =>
    whole.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// The amount as plain digits for a text field, without grouping.
String editableNumber(int amount, Currency currency) =>
    formatNumber(amount, currency).replaceAll(',', '').replaceAll('−', '-');

/// [amount] without its cents, for one that is only an estimate.
int wholeUnits(int amount) => amount.abs() < 100 * unitScale
    ? amount
    : (amount / unitScale).round() * unitScale;

/// A rate as digits: two decimals, or more for a small one.
String plainRate(double value) {
  if (value >= 10) return _trimmed(value.toStringAsFixed(2));
  if (value >= 1) return _trimmed(value.toStringAsFixed(4));
  // Four digits that say something, as in 0.003021.
  final zeros = (-math.log(value) / math.ln10).floor();
  return _trimmed(value.toStringAsFixed((zeros + 4).clamp(4, 12)));
}

/// Keeps two decimals, or none.
String _trimmed(String digits) {
  final whole = digits.replaceFirst(RegExp(r'\.0+$'), '');
  if (!whole.contains('.')) return whole;
  final [units, decimals] = whole.replaceFirst(RegExp(r'0+$'), '').split('.');
  return '$units.${decimals.padRight(2, '0')}';
}

/// `Rs 329.15`, in the currency that the rate gives.
String formatRate(double value, Currency currency) {
  final [whole, ...rest] = plainRate(value).split('.');
  return _withSymbol([_group(whole), ...rest].join('.'), currency);
}

/// Reads a rate typed by hand. Null when it isn't one.
double? parseRate(String text) {
  final value = double.tryParse(text.replaceAll(RegExp(r'[,\s]'), ''));
  return value != null && value.isFinite && value > 0 && value < 1e9
      ? value
      : null;
}

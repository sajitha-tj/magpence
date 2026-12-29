import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/currencies.dart';
import 'package:magpence/domain/money.dart';

void main() {
  final lkr = currencyByCode('LKR');
  final usd = currencyByCode('USD');
  final jpy = currencyByCode('JPY');
  final kwd = currencyByCode('KWD');

  test('shows decimals only when there are some', () {
    expect(formatNumber(1250000, lkr), '1,250');
    expect(formatNumber(1250500, lkr), '1,250.50');
    expect(formatNumber(50, lkr), '0.05');
    expect(formatNumber(1005, kwd), '1.005');
  });

  test('groups thousands', () {
    expect(formatNumber(999000, lkr), '999');
    expect(formatNumber(1000000, lkr), '1,000');
    expect(formatNumber(1234567890, lkr), '1,234,567.89');
  });

  test('puts a gap after letters but not after a sign', () {
    expect(formatMoney(5000, lkr), 'Rs 5');
    expect(formatMoney(5000, usd), r'$5');
  });

  test('puts the minus in front of the symbol', () {
    expect(formatMoney(-12500, usd), r'−$12.50');
    expect(formatMoney(0, usd), r'$0');
  });

  test('reads an amount typed by hand', () {
    expect(parseAmount('1,250.75', lkr), 1250750);
    expect(parseAmount(' -40 ', lkr), -40000);
    expect(parseAmount('−40', lkr), -40000);
    expect(parseAmount('.5', lkr), 500);
    expect(parseAmount('9' * 400, lkr), isNull);
    expect(parseAmount('1${'0' * 306}', lkr), isNull);
    for (final bad in ['', 'abc', '12a', '1.2.3', '--4', '5-']) {
      expect(parseAmount(bad, lkr), isNull, reason: '"$bad"');
    }
  });

  test('refuses an amount above the largest one', () {
    expect(parseAmount('999999999999', lkr), maxAmount);
    expect(parseAmount('1000000000000', lkr), isNull);
  });

  test('reads back what it writes', () {
    for (final amount in [0, 10, 1250500, -99990, maxAmount]) {
      expect(parseAmount(formatNumber(amount, lkr), lkr), amount);
      expect(parseAmount(editableNumber(amount, lkr), lkr), amount);
    }
  });

  test('rounds to the decimals of the currency', () {
    expect(amountFrom(10 / 3, lkr), 3330);
    expect(amountFrom(1.005, lkr), 1010);
    expect(amountFrom(0.1 + 0.2, lkr), 300);
    expect(amountFrom(2.5, jpy), 3000);
    expect(amountFrom(1.2345, kwd), 1235);
  });

  test('keeps the number when the currency changes', () {
    final amount = amountFrom(100, lkr);
    expect(formatMoney(amount, jpy), '¥100');
    expect(formatMoney(amount, kwd), 'KD 100');
  });

  test('starts from the currency of the phone region', () {
    expect(currencyForCountry('LK').code, 'LKR');
    expect(currencyForCountry('DE').code, 'EUR');
    expect(currencyForCountry('JP').code, 'JPY');
    expect(currencyForCountry('??').code, 'USD');
    expect(currencyForCountry(null).code, 'USD');
  });

  test('lists each currency and each country once', () {
    final codes = currencies.map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
    final countries = currencies.expand((c) => c.countries.split(' ')).toList();
    expect(countries.toSet().length, countries.length);
  });

  test('shows a number exactly as far as it is typed', () {
    for (final (typed, shown) in [
      ('', 'Rs 0'),
      ('0', 'Rs 0'),
      ('0.', 'Rs 0.'),
      ('0.0', 'Rs 0.0'),
      ('0.05', 'Rs 0.05'),
      ('12.', 'Rs 12.'),
      ('12.50', 'Rs 12.50'),
      ('1250', 'Rs 1,250'),
      ('1234567.0', 'Rs 1,234,567.0'),
    ]) {
      expect(formatTyped(typed, lkr), shown, reason: '"$typed"');
    }
    expect(formatTyped('5.0', usd), r'$5.0');
  });
}

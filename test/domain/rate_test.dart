import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/live_rates.dart';
import 'package:magpence/domain/currencies.dart';
import 'package:magpence/domain/money.dart';
import 'package:magpence/domain/rate.dart';
import 'package:magpence/domain/rate_text.dart';

void main() {
  test('asks for two currencies and says nothing else', () {
    expect(
      rateAddress('USD', 'LKR').toString(),
      'https://api.frankfurter.dev/v2/rates?base=USD&quotes=LKR',
    );
  });

  test('reads a live rate, and nothing that is not one', () {
    String answer({Object rate = 333.75, String day = '"2026-12-29"'}) =>
        '[{"date":$day,"base":"USD","quote":"LKR","rate":$rate}]';
    expect(readRate(answer(), 'USD', 'LKR'), (
      value: 333.75,
      day: '2026-12-29',
    ));
    for (final wrong in [
      '',
      '<html>',
      '{}',
      '[]',
      '[1, null, "x"]',
      answer(rate: 0),
      answer(rate: -1),
      answer(rate: 1e10),
      answer(rate: '"333"'),
      answer(rate: '1e999'),
      answer(day: '"today"'),
      answer(day: 'null'),
    ]) {
      expect(readRate(wrong, 'USD', 'LKR'), isNull, reason: wrong);
    }
    expect(readRate(answer(), 'EUR', 'LKR'), isNull);
  });

  group('the address of a bank', () {
    test('is on the internet and encrypted', () {
      expect(
        parseBankAddress(' rates.bank.lk/api/rates?lang=en#top ').toString(),
        'https://rates.bank.lk/api/rates?lang=en',
      );
      for (final wrong in [
        '',
        'rates',
        'http://bank.lk/rates',
        'file:///data/x',
        'javascript:alert(1)',
        'https://localhost/x',
        'https://router.local/x',
        'https://nas.home.arpa',
        'https://192.168.1.1/x',
        'https://0x7f.1/x',
        'https://2130706433/',
        'https://[::1]/x',
        'https://me:secret@bank.lk/x',
        'https://bank.lk:8443/x',
        'https://bank.lk/a b',
        'https://bank.lk/${'x' * 500}',
      ]) {
        expect(parseBankAddress(wrong), isNull, reason: wrong);
      }
    });

    test('never leads into the home network', () {
      for (final ip in [
        '0.0.0.0', '10.1.2.3', '100.64.0.1', '127.0.0.1', '169.254.169.254', //
        '172.16.0.1', '172.31.9.9', '192.168.1.1', '192.0.0.1', '198.18.0.1',
        '224.0.0.1', '255.255.255.255', '::', '::1', 'fe80::1', 'fd00::1',
        'ff02::1', '::ffff:192.168.1.1', '::ffff:127.0.0.1',
        '64:ff9b::c0a8:101', '2002:c0a8:101::1',
      ]) {
        expect(isPublicIp(InternetAddress(ip)), isFalse, reason: ip);
      }
      for (final ip in [
        '8.8.8.8', '100.63.0.1', '172.32.0.1', '192.169.0.1', '203.94.80.1', //
        '2606:4700::1111', '::ffff:8.8.8.8',
      ]) {
        expect(isPublicIp(InternetAddress(ip)), isTrue, reason: ip);
      }
    });
  });

  group('finds the rates in what a bank gives', () {
    List<(String, double)> find(String text) => [
      for (final f in findRates(text, 'USD', 'LKR')) (f.label, f.value),
    ];

    // A form that a bank uses.
    const list =
        '[{"currency":"Euro","currencyCode":"EUR","buyingRate":350.44,"sellingRate":361.54,"displayOrder":4},'
        '{"currency":"US Dollars","currencyCode":"USD","buyingRate":330.25,"sellingRate":337.5,"displayOrder":11}]';

    test('in a list, and again when the list has changed', () {
      expect(find(list), [
        ('USD, buying rate', 330.25),
        ('USD, selling rate', 337.5),
        ('USD, display order', 11),
      ]);
      final path = findRates(list, 'USD', 'LKR').first.path;
      expect(readFound(list, path), 330.25);
      final later =
          '[{"currencyCode":"AED","buyingRate":89},${list.substring(1)}'
              .replaceFirst('330.25', '"1,331.5"');
      expect(readFound(later, path), 1331.5);
      expect(readFound(list.replaceAll('USD', 'US'), path), isNull);
      expect(readFound(list.replaceAll('buyingRate', 'buy'), path), isNull);
      expect(readFound('<html>', path), isNull);
    });

    test('by name', () {
      expect(find('{"data":{"USD":{"buy":"330.25","sell":"337.50"}}}'), [
        ('USD, buy', 330.25),
        ('USD, sell', 337.5),
      ]);
      expect(find('{"rates":{"EUR":350,"USD":330.25}}'), [('USD', 330.25)]);
      expect(find('{"USDLKR":330.25,"EURLKR":350}'), [('USD', 330.25)]);
      expect(find('{"base":"USD","rates":{"LKR":330.25}}'), [
        ('USD, rates, lkr', 330.25),
      ]);
    });

    test('in the ways that banks write them', () {
      for (final (text, value) in [
        ('330.25', 330.25),
        ('330,25', 330.25),
        ('0,0030', 0.003),
        ('1,330.25', 1330.25),
        ('1.330,25', 1330.25),
        ('1 330,25', 1330.25),
        ('12,330', 12330.0),
        ('1.234.567', 1234567.0),
        ('Rs. 330.25', 330.25),
        ('LKR 330.25', 330.25),
        (r'$ 1.25', 1.25),
      ]) {
        expect(find('{"USD":"$text"}'), [('USD', value)], reason: text);
      }
      for (final text in ['2026-12-28', '10:30', '-5', 'n/a', '1,2,3.4.5']) {
        expect(find('{"USD":"$text"}'), isEmpty, reason: text);
      }
    });

    test('by a name that has the code in it', () {
      for (final name in ['US Dollar (USD)', 'USD/LKR', 'US Dollars']) {
        final text = '[{"name":"Euro","buy":350},{"name":"$name","buy":330}]';
        final found = findRates(text, 'USD', 'LKR');
        expect(found.single.value, 330, reason: name);
        expect(readFound(text, found.single.path), 330);
      }
      // An exact code wins, and a word is no code.
      expect(
        find(
          '[{"code":"EUR","note":"per USD","buy":350},{"code":"USD","buy":330}]',
        ),
        [('USD, buy', 330.0)],
      );
      expect(findRates('[{"text":"Try again","n":5}]', 'TRY', 'LKR'), isEmpty);
    });

    test('in rows without names', () {
      const rows = '[["EUR",350,361],["USD",330.25,"337,50"]]';
      expect(find(rows), [('USD, column 2', 330.25), ('USD, column 3', 337.5)]);
      final path = findRates(rows, 'USD', 'LKR').last.path;
      expect(readFound('[["AED",1,2],${rows.substring(1)}', path), 337.5);
      expect(readFound('[["EUR",350,361]]', path), isNull);
      expect(find('{"data":[["Currency","Buying Rate"],["USD",330.25]]}'), [
        ('USD, buying rate', 330.25),
      ]);
    });

    test('for one, for 100 or the other way round', () {
      expect(RateUnit.closest(330.25, 325), RateUnit.one);
      expect(RateUnit.closest(202.4, 2.1), RateUnit.hundred);
      expect(RateUnit.closest(20.6, 0.0206), RateUnit.thousand);
      expect(RateUnit.closest(0.003028, 330), RateUnit.inverse);
      expect(RateUnit.hundred.convert(202), 2.02);
      expect(RateUnit.inverse.convert(0.004), 250);
      expect(isFarOff(330, 300), isFalse);
      expect(isFarOff(33025, 330), isTrue);
    });

    test('for the right pair', () {
      const pairs =
          '[{"from":"USD","to":"EUR","rate":0.94},{"from":"USD","to":"LKR","rate":330.25}]';
      final found = findRates(pairs, 'USD', 'LKR');
      expect([for (final f in found) readFound(pairs, f.path)], [0.94, 330.25]);
    });

    test('and nothing where there is nothing', () {
      for (final text in [
        '', '<html>USD 330</html>', '[]', '{}', '"USD"', '[["USD"]]', //
        '{"USD":null}', '{"code":"USD","rate":"n/a"}', '{"code":"EUR","r":1}',
      ]) {
        expect(find(text), isEmpty, reason: text);
      }
      // Very deep or very long.
      expect(find('${'[' * 5000}1${']' * 5000}'), isEmpty);
      expect(
        find('{"USD":[${List.filled(5000, '330.5').join(',')}]}').length,
        lessThanOrEqualTo(40),
      );
      for (final path in ['', '{}', '[{}]', '[null]', '["a",-1]']) {
        expect(readFound(list, path), isNull, reason: path);
      }
    });
  });

  test('rates are written with the digits that matter', () {
    final rupee = currencyByCode('LKR'), dollar = currencyByCode('USD');
    expect(formatRate(329.15068, rupee), 'Rs 329.15');
    expect(formatRate(330, rupee), 'Rs 330');
    expect(formatRate(330.5, rupee), 'Rs 330.50');
    expect(formatRate(12500.5, rupee), 'Rs 12,500.50');
    expect(formatRate(3.4094, rupee), 'Rs 3.4094');
    expect(formatRate(0.0030212, dollar), r'$0.003021');
    expect(parseRate('1,329.15'), 1329.15);
    for (final wrong in ['', 'x', '0', '-1', 'NaN', 'Infinity', '1e12']) {
      expect(parseRate(wrong), isNull, reason: wrong);
    }
  });
}

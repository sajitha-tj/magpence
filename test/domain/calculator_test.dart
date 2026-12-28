import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/calculator.dart';

Calculator type(String keys, {int decimals = 2}) => keys
    .split('')
    .fold(const Calculator(), (c, k) => c.press(k, decimals: decimals));

void main() {
  group('works out', () {
    for (final (keys, result) in [
      ('5', 5),
      ('2+3', 5),
      ('10-3-2', 5),
      ('3-10', -7),
      ('6×7', 42),
      ('9÷4', 2.25),
      ('1200+350×2', 1900),
      ('100-20÷4', 95),
      ('8÷4×3', 6),
      ('2×3+4×5', 26),
      ('2+3×4×5', 62),
      ('100-2×3×4', 76),
      ('60÷2÷3+1', 11),
      ('1.5+2.25', 3.75),
      ('0', 0),
      ('', 0),
      ('12+', 12),
      ('12×3-', 36),
      ('12.', 12),
    ]) {
      test('"$keys" as $result', () => expect(type(keys).value, result));
    }

    test('nothing when dividing by zero', () {
      expect(type('5÷0').value, isNull);
      expect(type('5÷0+3').value, isNull);
    });
  });

  group('typing', () {
    for (final (what, keys, expression) in [
      ('an operator first does nothing', '+5', '5'),
      ('a second operator replaces the first', '5+×3', '5×3'),
      ('a second decimal point does nothing', '1.2.3', '1.23'),
      ('a third decimal place does nothing', '1.234', '1.23'),
      ('each number has its own decimals', '1.23+4.56', '1.23+4.56'),
      ('a decimal point alone gets a zero', '.5+.5', '0.5+0.5'),
      ('zeros at the start are dropped', '007', '7'),
      ('a zero inside a number stays', '100', '100'),
      ('delete takes off the last key', '12+3⌫⌫', '12'),
      ('delete on nothing does nothing', '1⌫⌫⌫', ''),
    ]) {
      test(what, () => expect(type(keys).expression, expression));
    }

    test('follows the decimals of the currency', () {
      expect(type('1.5', decimals: 0).expression, '15');
      expect(type('1.2345', decimals: 3).expression, '1.234');
    });

    test('stops at a length that fits on the screen', () {
      final long = type('1' * 60).expression;
      expect(long.length, lessThan(30));
    });
  });

  test('knows a sum from a plain number', () {
    expect(type('12').isSum, isFalse);
    expect(type('12+').isSum, isTrue);
    expect(type('12+3').isSum, isTrue);
  });
}

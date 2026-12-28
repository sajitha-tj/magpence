import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';

Recurring _item(
  DateTime start, {
  Repeat repeat = Repeat.month,
  int every = 1,
  DateTime? end,
}) => Recurring(
  id: 'a',
  type: EntryType.expense,
  amount: 1000,
  accountId: 'cash',
  categoryId: 'food',
  start: start,
  repeat: repeat,
  every: every,
  end: end,
);

void main() {
  test('the 31st is the last day of a shorter month, and comes back', () {
    expect(_item(DateTime(2027, 12, 31)).dates(until: DateTime(2028, 5, 30)), [
      DateTime(2027, 12, 31),
      DateTime(2028, 1, 31),
      DateTime(2028, 2, 29),
      DateTime(2028, 3, 31),
      DateTime(2028, 4, 30),
    ]);
  });

  test('29 February is the 28th in other years', () {
    expect(
      _item(
        DateTime(2028, 2, 29),
        repeat: Repeat.year,
      ).dates(until: DateTime(2032, 12)),
      [
        DateTime(2028, 2, 29),
        DateTime(2029, 2, 28),
        DateTime(2030, 2, 28),
        DateTime(2031, 2, 28),
        DateTime(2032, 2, 29),
      ],
    );
  });

  test('can come every few days, weeks, months or years', () {
    final start = DateTime(2026, 12, 28);
    DateTime second(Repeat repeat, int every) =>
        _item(start, repeat: repeat, every: every).nextAfter(start)!;
    expect(second(Repeat.day, 1), DateTime(2026, 12, 29));
    expect(second(Repeat.day, 10), DateTime(2027, 1, 7));
    expect(second(Repeat.week, 1), DateTime(2027, 1, 4));
    expect(second(Repeat.week, 2), DateTime(2027, 1, 11));
    expect(second(Repeat.month, 1), DateTime(2027, 1, 28));
    expect(second(Repeat.month, 3), DateTime(2027, 3, 28));
    expect(second(Repeat.year, 1), DateTime(2027, 12, 28));
    expect(second(Repeat.year, 2), DateTime(2028, 12, 28));
  });

  test('the first date counts, and so does the last', () {
    final r = _item(
      DateTime(2026, 12, 1),
      repeat: Repeat.week,
      end: DateTime(2026, 12, 15),
    );
    expect(r.dates(until: DateTime(2027)), [
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 8),
      DateTime(2026, 12, 15),
    ]);
    expect(r.nextAfter(DateTime(2026, 12, 8)), DateTime(2026, 12, 15));
    expect(r.nextAfter(DateTime(2026, 12, 15)), isNull);
    expect(r.nextAfter(DateTime(2026, 11, 1)), DateTime(2026, 12, 1));
  });

  // The dates after a day are worked out without counting from the start.
  test('starting from any day gives the same dates', () {
    for (final repeat in Repeat.values) {
      for (final every in [1, 2, 5]) {
        final r = _item(DateTime(2024, 1, 31), repeat: repeat, every: every);
        final until = DateTime(2027, 3, 1);
        final all = r.dates(until: until).toList();
        for (var i = 0; i < 1200; i += 7) {
          final after = DateTime(2024, 1, 1 + i);
          expect(
            r.dates(after: after, until: until),
            all.where((d) => d.isAfter(after)),
            reason: '$repeat $every after $after',
          );
        }
      }
    }
  });

  test('says when it comes', () {
    final monday = DateTime(2026, 12, 28);
    expect(describeRepeat(Repeat.day, 1, monday), 'Every day');
    expect(describeRepeat(Repeat.day, 3, monday), 'Every 3 days');
    expect(describeRepeat(Repeat.week, 1, monday), 'Weekly on Monday');
    expect(describeRepeat(Repeat.week, 2, monday), 'Every 2 weeks on Monday');
    expect(describeRepeat(Repeat.year, 1, monday), 'Yearly on 28 December');
    for (final (day, text) in [
      (1, '1st'), (2, '2nd'), (3, '3rd'), (4, '4th'), (11, '11th'), //
      (12, '12th'), (13, '13th'), (21, '21st'), (22, '22nd'), (23, '23rd'),
      (28, '28th'), (31, '31st, or the last day'),
    ]) {
      expect(
        describeRepeat(Repeat.month, 1, DateTime(2026, 12, day)),
        'Monthly on the $text',
      );
    }
  });
}

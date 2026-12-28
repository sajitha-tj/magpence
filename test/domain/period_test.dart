import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/period.dart';

void main() {
  const december = Period(PeriodMode.month, 2026, 12);
  final year = december.withMode(PeriodMode.year);
  final all = december.withMode(PeriodMode.all);

  test('a month runs from its first minute to its last', () {
    expect(december.contains(DateTime(2026, 11, 30, 23, 59)), isFalse);
    expect(december.contains(DateTime(2026, 12)), isTrue);
    expect(december.contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
    expect(december.contains(DateTime(2027)), isFalse);
    expect(december.contains(DateTime(2025, 12, 15)), isFalse);
  });

  test('a year holds all its months, and all time holds everything', () {
    expect(year.contains(DateTime(2026)), isTrue);
    expect(year.contains(DateTime(2025, 12, 31)), isFalse);
    expect(all.contains(DateTime(1999)), isTrue);
  });

  test('steps over the end of a year', () {
    expect(december.step(1).label, 'January 2027');
    expect(december.step(-1).label, 'November 2026');
    expect(december.step(-12).label, 'December 2025');
    expect(year.step(1).label, '2027');
    expect(all.step(1).label, 'All time');
  });

  test('writes dates', () {
    final day = DateTime(2026, 12, 28);
    expect(longDate(day), 'Monday, 28 December');
    expect(shortDate(day, DateTime(2026)), 'Mon 28 Dec');
    expect(shortDate(day, DateTime(2027)), 'Mon 28 Dec 2026');
  });
}

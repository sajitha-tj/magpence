import 'dart:convert';

import 'package:clock/clock.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/recurring.dart';
import '../domain/reminders.dart';

/// How many days reminders go on for without the app being opened.
const reminderDaysAhead = 62;

/// More records than this on one day share a notification.
const _mostApart = 3;

/// Every reminder of the days to come, as text for Android, which only shows
/// them at their time. The ones whose time has passed today are there too while
/// they hold, so that Android takes away any other that it still shows.
///
/// Times have no time zone, as `2026-12-28T20:00`, so a reminder keeps its hour
/// when the phone travels.
String reminderData(AppStore store) {
  final now = clock.now();
  final today = DateTime(now.year, now.month, now.day);
  return jsonEncode([
    if (store.remindsOf(Reminder.day)) ..._days(store, today),
    if (store.remindsOf(Reminder.bills)) ..._bills(store, today),
    if (store.remindsOf(Reminder.waiting)) ..._waiting(store, today),
    if (store.remindsOf(Reminder.backup)) ..._backups(store, today),
  ]);
}

DateTime _after(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

// In UTC, where every day has 24 hours.
int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String _time(DateTime day, [int minutes = 0]) {
  String two(int n) => '$n'.padLeft(2, '0');
  return '${_date(day)}T${two(minutes ~/ 60)}:${two(minutes % 60)}';
}

String _date(DateTime day) => day.toIso8601String().substring(0, 10);

/// What a notification says from a day on, as `due tomorrow` is only right for
/// one day. [more] is what it says when it is opened up.
typedef _Words = ({DateTime from, String title, String? text, String? more});

/// One notification. Two with the same [id] are never shown together. What the
/// lock screen says is only [label], when it hides what is private.
Map<String, Object?> _notice(
  AppStore store,
  Reminder reminder,
  String id,
  DateTime day, {
  required String label,
  required String link,
  required List<_Words> words,
  DateTime? until,
  int? every,
  List<(String, String)> buttons = const [],
}) => {
  'id': id,
  'at': _time(day, store.reminderTime(reminder)),
  'label': label,
  'link': link,
  'words': [
    for (final w in words)
      {
        'from': _time(w.from),
        'title': w.title,
        'text': ?w.text,
        'more': ?w.more,
      },
  ],
  'until': ?(until == null ? null : _time(until)),
  // At most once in so many days.
  'every': ?every,
  'buttons': [
    for (final (text, link) in buttons) {'text': text, 'link': link},
  ],
};

Iterable<Map<String, Object?>> _days(AppStore store, DateTime today) {
  final recorded = {for (final e in store.records) _date(e.when)};
  return [
    for (var i = 0; i < reminderDaysAhead; i++)
      if (_after(today, i) case final day
          when store.reminderDays.contains(day.weekday) &&
              !recorded.contains(_date(day)))
        _notice(
          store,
          Reminder.day,
          'day',
          day,
          label: 'Record your day',
          link: 'home',
          until: _after(day, 1),
          words: [
            (
              from: day,
              title: 'Anything to add today?',
              text: 'Nothing is recorded for today yet.',
              more: null,
            ),
          ],
          buttons: const [('Add expense', 'add'), ('Add income', 'income')],
        ),
  ];
}

/// Whether the record of [r] on [date] is still to come or waits. One that adds
/// itself still holds after it was added, as the bill is due all the same.
bool _isOpen(AppStore store, Recurring r, DateTime date) {
  final e = store.recordOnDate(r.id, date);
  if (e == null) return r.addedUntil?.isBefore(date) ?? true;
  if (e.deletedAt != null || store.isLocked(e)) return false;
  return e.pending || !r.asks;
}

Iterable<Map<String, Object?>> _bills(AppStore store, DateTime today) {
  final before = store.remindBefore;
  final byDate = <DateTime, List<Recurring>>{};
  for (final r in store.recurring) {
    if (r.type != EntryType.expense || !r.remind || store.hasStopped(r)) {
      continue;
    }
    // On the day itself, the one about approval says it all.
    if (before == 0 && r.asks && store.remindsOf(Reminder.waiting)) continue;
    for (final date in r.dates(
      // One that is set for the days before is over on the day itself.
      after: before == 0 ? _after(today, -1) : today,
      until: _after(today, reminderDaysAhead),
    )) {
      if (_isOpen(store, r, date)) (byDate[date] ??= []).add(r);
    }
  }
  return [
    for (final MapEntry(key: date, value: bills) in byDate.entries)
      _notice(
        store,
        Reminder.bills,
        'bills-${_date(date)}',
        _after(date, -before),
        label: 'Upcoming bills',
        link: 'recurring',
        until: before == 0 ? _after(date, 1) : date,
        words: [
          for (var left = before; left >= (before == 0 ? 0 : 1); left--)
            (
              from: _after(date, -left),
              title:
                  '${bills.length == 1 ? '${store.nameOf(bills.single)} is' : '${bills.length} bills are'} '
                  'due ${switch (left) {
                    0 => 'today',
                    1 => 'tomorrow',
                    _ => 'in $left days',
                  }}',
              text: _text(store, bills, date),
              more: _more(store, bills, date),
            ),
        ],
      ),
  ];
}

Iterable<Map<String, Object?>> _waiting(AppStore store, DateTime today) {
  final byDate = <DateTime, List<Recurring>>{};
  for (final r in store.recurring) {
    if (!r.asks || store.hasStopped(r)) continue;
    for (final date in [
      // Of the ones so far only the last, or a daily one would fill the phone.
      ?r.lastBy(today),
      ...r.dates(after: today, until: _after(today, reminderDaysAhead)),
    ]) {
      (byDate[date] ??= []).add(r);
    }
  }
  final notices = <Map<String, Object?>>[];
  for (final MapEntry(key: date, value: all) in byDate.entries) {
    final open = [
      for (final r in all)
        if (_isOpen(store, r, date)) r,
    ];
    if (open.isEmpty) continue;
    // Counted before any was approved, so that the rest stay together.
    final together = all.length > _mostApart;
    for (final some in together ? [open] : open.map((r) => [r])) {
      final r = some.length == 1 ? some.single : null;
      final record = r == null ? null : '${r.id}:${_date(date)}';
      notices.add(
        _notice(
          store,
          Reminder.waiting,
          together ? 'waiting-${_date(date)}' : 'waiting-${r!.id}',
          date,
          label: 'Waiting for approval',
          link: 'home',
          words: [
            (
              from: date,
              title: r == null
                  ? '${some.length} records are waiting for approval'
                  : '${_nameOf(store, r, date)} is waiting for approval',
              text: _text(store, some, date),
              more: _more(store, some, date),
            ),
          ],
          buttons: [
            if (record != null) ...[
              ('Approve', 'approve:$record'),
              ('Skip', 'skip:$record'),
            ],
          ],
        ),
      );
    }
  }
  return notices;
}

Iterable<Map<String, Object?>> _backups(AppStore store, DateTime today) {
  final last = store.lastBackup;
  // The records are the newest first.
  final since = last ?? store.records.lastOrNull?.when;
  if (since == null) return const [];
  final first = _after(since, backupAge + 1);
  final passed = _daysBetween(first, today);
  return [
    for (
      var day = passed <= 0
          ? first
          : _after(first, passed ~/ backupEvery * backupEvery);
      _daysBetween(today, day) < reminderDaysAhead;
      day = _after(day, backupEvery)
    )
      _notice(
        store,
        Reminder.backup,
        'backup',
        day,
        label: 'Backup',
        link: 'backup',
        every: backupEvery,
        until: _after(day, backupEvery),
        words: [
          for (var i = 0; i < (last == null ? 1 : backupEvery); i++)
            (
              from: _after(day, i),
              title: 'Time for a backup',
              text: last == null
                  ? 'You haven’t made one yet.'
                  : 'The last one is '
                        '${_daysBetween(last, _after(day, i))} days old.',
              more: null,
            ),
        ],
        buttons: const [('Back up', 'backup')],
      ),
  ];
}

/// The record itself can have been given another name or amount.
String _nameOf(AppStore store, Recurring r, DateTime date) {
  final e = store.recordOnDate(r.id, date);
  if (e == null) return store.nameOf(r);
  return e.note.isNotEmpty ? e.note : store.category(e.categoryId)?.name ?? '';
}

/// `Rs 45,000 from Bank`
String _amountOf(AppStore store, Recurring r, DateTime date) {
  final e = store.recordOnDate(r.id, date);
  final account = e?.accountId ?? r.accountId;
  final amount = formatMoney(e?.amount ?? r.amount, store.currencyOf(account));
  final way = (e?.type ?? r.type) == EntryType.income ? 'to' : 'from';
  return '$amount $way ${store.account(account)?.name ?? ''}';
}

/// The line below the title: the amount of one, or the names of several.
String? _text(AppStore store, List<Recurring> all, DateTime date) {
  if (all.length == 1) {
    return store.hideInReminders ? null : _amountOf(store, all.single, date);
  }
  final names = [for (final r in all) _nameOf(store, r, date)];
  return names.length <= 3
      ? '${names.take(names.length - 1).join(', ')} and ${names.last}'
      : '${names.take(2).join(', ')} and ${names.length - 2} more';
}

/// Several with a line for each, and with their amounts.
String? _more(AppStore store, List<Recurring> all, DateTime date) {
  if (all.length == 1) return null;
  const most = 6;
  return [
    for (final r in all.take(most))
      store.hideInReminders
          ? _nameOf(store, r, date)
          : '${_nameOf(store, r, date)}: ${_amountOf(store, r, date)}',
    if (all.length > most) 'and ${all.length - most} more',
  ].join('\n');
}

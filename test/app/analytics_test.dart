import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/analytics_screen.dart';
import 'package:magpence/ui/charts.dart';
import 'package:magpence/ui/theme.dart';
import 'package:magpence/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Today is Monday 28 December 2026 in every test.
DateTime on(int month, int day, [int year = 2026]) =>
    DateTime(year, month, day, 12);

Finder day(int day) => find.byKey(ValueKey('day $day'));
Finder month(int month) => find.byKey(ValueKey('month ${month - 1}'));

Entry income(num rupees, DateTime when) =>
    record(rupees, type: EntryType.income, when: when);

/// Shows a whole page at once.
const tall = Size(390, 2600);

void main() {
  group('the total', () {
    appTest('is compared with the same days of last month', (app) async {
      await app.save([
        income(1000, on(12, 1)),
        record(300, when: on(12, 5)),
        income(900, on(11, 1)),
        record(400, when: on(11, 28)),
        record(5000, when: on(11, 29)),
      ]);
      await app.tab('Analytics');
      app.sees('Saved in December');
      app.sees('Rs 700');
      app.sees('Rs 200 more than by 28 November');
      app.sees('+1,000');
      app.sees('−300');
    });

    appTest('says how much was overspent', (app) async {
      await app.save([
        income(900, on(6, 1)),
        record(970, when: on(6, 5)),
        income(500, on(5, 1)),
        record(230, when: on(5, 31)),
        income(50, on(4, 1)),
        record(150, when: on(4, 1)),
        record(120, when: on(3, 1)),
      ]);
      await app.tab('Analytics');
      app.sees('Nothing recorded in December');
      await app.tap('December 2026');
      await app.tap('June');
      app.sees('Overspent in June');
      app.sees('Rs 70');
      Color? amount(String text) =>
          app.tester.widget<Text>(find.text(text)).style?.color;
      Color? card(String text) => app.tester
          .widget<Panel>(
            find.ancestor(of: find.text(text), matching: find.byType(Panel)),
          )
          .color;
      final colors = palettes['magpie']!.$1;
      expect(amount('Rs 70'), overspentInk);
      expect(card('Rs 70'), overspentCard);
      app.sees('You saved Rs 270 in May');
      await app.button('Earlier');
      expect(amount('Rs 270'), colors.heroInk);
      expect(card('Rs 270'), colors.hero);
      app.sees('You overspent Rs 100 in April');
      await app.button('Earlier');
      app.sees('Rs 20 less than in March');
      await app.button('Earlier');
      expect(find.textContaining('than'), findsNothing);
    });
  });

  appTest('an overspent month that is not over keeps its colour', (app) async {
    await app.save([record(47, when: on(12, 5))]);
    await app.tab('Analytics');
    for (final (tab, title) in [
      ('Month', 'Overspent in December'),
      ('Year', 'Overspent in 2026'),
      ('All', 'Overspent in all'),
    ]) {
      await app.tap(tab);
      final card = app.tester.widget<Panel>(
        find.ancestor(of: find.text(title), matching: find.byType(Panel)),
      );
      expect(card.color, palettes['magpie']!.$1.hero, reason: tab);
    }
  });

  group('the period', () {
    appTest('stops at today, and goes back by month and year', (app) async {
      await app.save([
        record(1, when: on(12, 2)),
        record(2, when: on(12, 2, 2025)),
        record(4, when: on(3, 2, 2024)),
      ]);
      await app.tab('Analytics');
      IconButton later() => app.tester.widget(
        find.ancestor(
          of: find.byTooltip('Later'),
          matching: find.byType(IconButton),
          matchRoot: true,
        ),
      );
      expect(later().onPressed, isNull);
      await app.tap('Year');
      app.sees('Overspent in 2026');
      expect(later().onPressed, isNull);
      await app.button('Earlier');
      app.sees('Overspent in 2025');
      app.sees('Rs 2 less than in 2024');
      expect(later().onPressed, isNotNull);
      await app.tap('2025');
      await app.tap('2024');
      app.sees('Overspent in 2024');
      await app.tester.drag(find.byType(ListView), const Offset(0, 5000));
      await app.settle();
      await app.tap('Month');
      app.sees('December 2024');
      app.sees('Nothing recorded in December');
      await app.tap('December 2024');
      await app.button('Year after');
      await app.tap('March');
      app.sees('March 2025');
    });

    appTest('never lands on a month still to come', (app) async {
      await app.save([record(1, when: on(12, 2, 2025))]);
      await app.tab('Analytics');
      await app.tap('December 2026');
      await app.button('Year before');
      await app.tap(find.widgetWithText(PillChoice, 'December'));
      app.sees('December 2025');
      await app.tap('Year');
      await app.button('Later');
      await app.tap('Month');
      app.sees('December 2026');
    });
  });

  group('categories', () {
    appTest('are listed with what changed, and open a page', (app) async {
      await app.save([
        record(300, note: 'Lunch', when: on(12, 5)),
        record(100, category: transport, when: on(12, 6)),
        record(50, category: other, when: on(12, 6)),
        income(1000, on(12, 1)),
        record(120, note: 'Old lunch', when: on(11, 5)),
        record(180, category: transport, when: on(11, 6)),
        record(50, category: other, when: on(11, 6)),
      ]);
      await app.tab('Analytics');
      await app.seesIn('By category', 'Compared with 1 to 28 November');
      await app.seesIn('By category', '180 more');
      await app.seesIn('By category', '80 less');
      await app.seesIn('By category', 'the same');
      await app.tap('Food');
      app.sees('Rs 300');
      app.sees('180 more than by 28 November');
      app.sees('67% of what you spent in December');
      app.sees('The dashed line is your average, 210 a month');
      app.sees('Lunch');
      app.doesNotSee('Old lunch');
      await app.button('Earlier');
      app.sees('Rs 120');
      app.sees('34% of what you spent in November');
      await app.tap('See all in Transactions');
      app.sees('November 2026');
      app.sees('Search notes and tags');
      app.sees('Old lunch');
      app.doesNotSee('Lunch');
    });

    appTest('show income apart', (app) async {
      await app.save([income(1000, on(12, 1))]);
      await app.tab('Analytics');
      app.sees('No expenses recorded in December.');
      await app.tap(find.widgetWithText(InkWell, 'Income').first);
      await app.tap('Salary');
      app.sees('100% of what you earned in December');
      // One month makes no line.
      expect(find.byType(TrendLine), findsNothing);
    });

    appTest('leave comparisons out of the first month', (app) async {
      await app.save([record(300, when: on(12, 5))]);
      await app.tab('Analytics');
      await app.scrollTo(find.text('Food'));
      expect(find.textContaining('Compared'), findsNothing);
      expect(find.textContaining('more'), findsNothing);
      await app.tap(find.widgetWithText(InkWell, 'Income').first);
      app.sees('No income recorded in December.');
    });
  });

  group('the budget', () {
    appTest('shows what is spent of it', (app) async {
      await app.store.saveBudget(budgetOf(1000));
      await app.save([record(300, when: on(12, 5))]);
      await app.tab('Analytics');
      await app.seesIn('Against your budget', '300 of 1,000 spent');
      await app.seesIn('Against your budget', 'Limit 1,000');
      await app.save([record(900, when: on(12, 6))]);
      await app.seesIn('Against your budget', 'Exceeded by 200');
      await app.tester.drag(find.byType(ListView), const Offset(0, 5000));
      await app.settle();
      await app.tap('Year');
      expect(find.byType(BudgetLine), findsNothing);
    });

    appTest('can be set for this month, not for one that is over', (app) async {
      await app.save([
        record(300, when: on(12, 5)),
        record(300, when: on(11, 5)),
      ]);
      await app.tab('Analytics');
      await app.scrollTo(find.text('You don’t have a budget for December.'));
      await app.tap('Set a budget');
      await app.back();
      await app.tester.drag(find.byType(ListView), const Offset(0, 5000));
      await app.settle();
      await app.button('Earlier');
      await app.scrollTo(find.text('Daily spending'));
      app.doesNotSee('Against your budget');
    });
  });

  group('days', () {
    appTest('show their total, and open their records', (app) async {
      await app.save([
        record(300, note: 'Lunch', when: on(12, 4)),
        record(100, note: 'Bus', when: on(12, 4)),
        record(160, note: 'Tea', when: on(12, 5)),
        income(1000, on(12, 4)),
      ]);
      await app.tab('Analytics');
      await app.seesIn(
        'Daily spending',
        'Friday 4 December was the highest, at 400',
      );
      await app.seesIn('Daily spending', '20 a day on average');
      await app.tap(day(3));
      app.sees('Nothing spent');
      await app.tap(day(4));
      app.doesNotSee('Nothing spent');
      await app.tap('Friday, 4 December');
      app.sees('Lunch');
      app.sees('Bus');
      app.doesNotSee('Tea');
      app.doesNotSee('+1,000');
    });

    appTest('to come cannot be picked', (app) async {
      await app.save([record(300, when: on(12, 4))]);
      await app.tab('Analytics');
      await app.tap(day(31));
      expect(find.textContaining('31 December'), findsNothing);
      await app.tap(day(28));
      app.sees('Monday, 28 December');
      await app.tap(day(28));
      app.doesNotSee('Monday, 28 December');
    });

    appTest(
      'keep the legend and the average on one line',
      size: const Size(700, 900),
      (app) async {
        await app.save([record(300, when: on(12, 4))]);
        await app.tab('Analytics');
        await app.scrollTo(find.byType(LevelLegend));
        Rect at(String text) => app.tester.getRect(find.text(text));
        final average = find.textContaining('a day on average');
        final left = app.tester.getRect(average);
        expect(at('Less').center.dy, left.center.dy);
        expect(at('Less').height, left.height);
        expect(at('More').height, left.height);
        final calendar = app.tester.getRect(find.byType(DayCalendar));
        expect(left.left, calendar.left);
        expect(at('More').right, calendar.right);
      },
    );
  });

  appTest('months show their numbers when tapped', (app) async {
    await app.save([
      income(900, on(6, 1)),
      record(970, when: on(6, 5)),
      record(10, when: on(12, 5)),
      income(20, on(12, 5)),
    ]);
    await app.tab('Analytics');
    await app.seesIn('Month by month in 2026', 'You overspent in June only');
    await app.tap(month(6));
    await app.seesIn('Month by month in 2026', 'Overspent by 70');
    app.sees('+900');
    app.sees('−970');
    double right(String text) => app.tester.getRect(find.text(text)).right;
    expect(right('Overspent by 70'), right('−970'));
    await app.tap(month(12));
    await app.seesIn('Month by month in 2026', 'Saved 10');
    await app.tap(month(1));
    await app.seesIn('Month by month in 2026', 'Nothing recorded');
  });

  appTest('tags show what they cost in this period', (app) async {
    final trip = await app.store.addTag('trip');
    await app.save([
      record(30, note: 'Hotel', tags: [trip], when: on(12, 5)),
      record(12, note: 'Boat', tags: [trip], when: on(10, 5)),
    ]);
    await app.tab('Analytics');
    await app.seesIn('Top tags', '−30');
    await app.tap('#trip');
    app.sees('#trip in December');
    app.sees('Hotel');
    app.doesNotSee('Boat');
  });

  appTest('invites the first record when there is none', (app) async {
    await app.tab('Analytics');
    app.sees('Nothing to show yet');
    app.doesNotSee('Month');
    app.sees('Import a file');
    await app.tap(find.widgetWithText(FilledButton, 'Add a transaction'));
    expect(find.byKey(const ValueKey('key 1')), findsOneWidget);
  });

  appTest('leaves transfers out', (app) async {
    final bank = await app.addAccount('Bank');
    await app.save([record(500, type: EntryType.transfer, to: bank)]);
    await app.tab('Analytics');
    app.sees('Nothing recorded in December');
  });

  appTest('accounts open from Home', (app) async {
    await app.scrollTo(find.text('Open accounts'));
    expect(find.bySemanticsLabel('Open accounts'), findsOneWidget);
    await app.tap('Open accounts');
    app.sees('Total balance');
  });

  group('the trend of a year', () {
    appTest('needs two months of records', size: tall, (app) async {
      await app.save([record(300)]);
      await app.tab('Analytics');
      expect(find.text('Spending in 2026'), findsNothing);
      await app.tap('Year');
      expect(
        find.textContaining('once you have records in two months'),
        findsOneWidget,
      );
      expect(find.byType(TrendLine), findsNothing);

      await app.save([record(100, when: on(11, 5))]);
      await app.settle();
      app.sees('The dashed line is your average, 200 a month');
      expect(find.byType(TrendLine), findsOneWidget);
    });

    appTest('leaves out income', size: tall, (app) async {
      await app.save([
        record(100, when: on(11, 5)),
        record(300),
        income(5000, on(12, 1)),
      ]);
      await app.tab('Analytics');
      await app.tap('Year');
      app.sees('The dashed line is your average, 200 a month');
    });
  });

  group('all time', () {
    appTest('adds everything up since the first record', size: tall, (
      app,
    ) async {
      await app.store.saveAccount(
        name: 'Bank',
        icon: 'bank',
        openingBalance: 40000,
      );
      final bank = app.store.accounts.last.id;
      await app.save([
        record(20, when: on(12, 5)),
        record(90, category: transport, when: on(4, 2, 2025)),
        income(500, on(3, 4, 2025)),
        record(100, type: EntryType.transfer, to: bank, when: on(5, 1)),
      ]);
      await app.tab('Analytics');
      await app.tap('All');
      app.sees('Since 4 March 2025');
      app.sees('Saved in all');
      app.sees('Rs 390');
      app.sees('+500');
      app.sees('−110');
      app.sees('What you have');
      // 290 in cash, and 140 in the bank.
      app.sees('Rs 430');
      app.sees('Rs 290');
      app.sees('Rs 140');
      app.sees('390 more than when you started');
      app.sees('Most expensive month');
      app.sees('April 2025');
      app.sees('March 2025');
      app.sees('The average of 21 months');
      expect(find.byTooltip('Earlier'), findsNothing);
      expect(find.textContaining('Compared with'), findsNothing);

      await app.tap('Month');
      app.sees('Overspent in December');
      expect(find.text('What you have'), findsNothing);
    });

    appTest('works from the first day', size: tall, (app) async {
      await app.save([record(70)]);
      await app.tab('Analytics');
      await app.tap('All');
      app.sees('Since 28 December 2026');
      app.sees('Overspent in all');
      app.sees('70 less than when you started');
      expect(find.textContaining('Only December has records'), findsOneWidget);
      expect(find.text('Highlights'), findsNothing);
      await app.tap('Income');
      app.sees('No income recorded so far.');
    });

    appTest('shows the usual months of one category', size: tall, (app) async {
      await app.save([
        record(500, when: on(4, 1, 2025)),
        record(300, when: on(4, 1)),
        record(900, category: transport, when: on(6, 1)),
      ]);
      await app.tab('Analytics');
      await app.tap('All');
      app.sees('You usually spend the most in June');
      app.sees('An average of 1 to 2 years for each month');
      await app.tap('All categories');
      await app.tap(find.text('Food').last);
      app.sees('You usually spend the most in April');
      await app.tap(find.byKey(const ValueKey('usual 3')));
      expect(find.text('400'), findsNWidgets(2));
      await app.tap(find.byKey(const ValueKey('usual 3')));
      expect(find.text('400'), findsOneWidget);

      await app.tap(find.text('Food').last);
      await app.tap('All categories');
      app.sees('You usually spend the most in June');
    });

    appTest('opens a category with all its records', size: tall, (app) async {
      await app.save([
        record(30, when: on(4, 1, 2025)),
        record(30, when: on(12, 1)),
        record(60, category: transport),
      ]);
      await app.tab('Analytics');
      await app.tap('All');
      await app.tap(find.text('Food').first);
      app.sees('Since 1 April 2025');
      app.sees('Rs 60');
      app.sees('50% of what you spent so far');
      app.sees('Food so far');
      app.sees('Last 12 months');
      await app.tap('See all in Transactions');
      app.sees('Expenses Rs 60');
    });
  });
}

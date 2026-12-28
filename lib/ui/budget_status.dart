import '../data/store.dart';
import '../domain/budget.dart';
import '../domain/money.dart';
import '../domain/period.dart';

/// What to say after a change took the budget of the month of [date] past 80%
/// or 100%. [before] is how it stood. Empty when there is nothing to say.
String budgetAlert(AppStore store, DateTime date, BudgetStatus? before) {
  final now = store.budgetStatus(date);
  if (now == null || now.step <= (before?.step ?? 0)) return '';
  final budget = 'your ${monthNames[date.month - 1]} budget';
  return now.exceeded
      ? '. You are ${formatMoney(-now.left, store.currency)} over $budget.'
      : now.left == 0
      ? '. That is all of $budget.'
      : '. You have used ${(now.used * 100).floor()}% of $budget.';
}

/// `for the next 4 days`, or `for today` on the last day.
String daysAhead(int days) =>
    days == 1 ? 'for today' : 'for the next $days days';

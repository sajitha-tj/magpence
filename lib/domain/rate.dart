/// Where a rate comes from: looked up, worked out from the last time money
/// was moved, or typed in.
enum RateKind { live, moved, typed }

/// What one unit of another currency is worth in the currency of the app.
class Rate {
  const Rate(this.value, this.date, this.kind);

  final double value;
  final DateTime date;
  final RateKind kind;
}

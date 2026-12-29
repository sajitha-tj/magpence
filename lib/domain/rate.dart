import 'dart:math' as math;

/// Where a rate comes from: looked up, worked out from the last time money
/// was moved, or typed in.
enum RateKind { live, moved, typed }

/// How much of the currency a bank's number is for, or [inverse] when the
/// number says what one of the app's own currency is worth instead.
enum RateUnit {
  one(1),
  hundred(100),
  thousand(1000),
  inverse(1);

  const RateUnit(this.amount);

  final int amount;

  /// What one unit is worth.
  double convert(double value) => this == inverse ? 1 / value : value / amount;

  /// The one that brings [value] closest to [usual], a rate that is known.
  static RateUnit closest(double value, double usual) {
    double distance(RateUnit unit) =>
        (math.log(unit.convert(value)) - math.log(usual)).abs();
    return values.reduce((a, b) => distance(b) < distance(a) ? b : a);
  }
}

/// Whether [value] is so far from [usual] that it is more likely to be
/// another number than a new rate.
bool isFarOff(double value, double usual) => (value - usual).abs() > usual / 4;

/// What one unit of another currency is worth in the currency of the app.
class Rate {
  const Rate(this.value, this.date, this.kind);

  final double value;
  final DateTime date;
  final RateKind kind;
}

/// Company-approved expense and travel allowance rates.
/// Keep these in one place so UI and calculations stay in sync.
class ExpenseRates {
  const ExpenseRates({
    this.hqPerDay = 175,
    this.exHqPerDay = 250,
    this.outstationPerDay = 600,
    this.travelPerKm = 2.75,
    this.exHqMinOneWayKm = 30,
  });

  final double hqPerDay;
  final double exHqPerDay;
  final double outstationPerDay;
  final double travelPerKm;
  final double exHqMinOneWayKm;

  static const ExpenseRates company = ExpenseRates();

  double hqAllowance(int eligibleDays) =>
      eligibleDays.clamp(0, 366) * hqPerDay;

  double exHqAllowance(int eligibleDays) =>
      eligibleDays.clamp(0, 366) * exHqPerDay;

  double outstationAllowance(int eligibleDays) =>
      eligibleDays.clamp(0, 366) * outstationPerDay;

  double travelAllowance(double approvedKm) =>
      (approvedKm < 0 ? 0 : approvedKm) * travelPerKm;

  bool isExHqEligible(double oneWayKm) => oneWayKm >= exHqMinOneWayKm;
}
